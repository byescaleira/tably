import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class StoreModel {
    public private(set) var products: [ShopItem: StoreProduct] = [:]
    public private(set) var hasLoaded = false
    public private(set) var hasRefreshed = false
    public private(set) var introEligible: Set<ShopItem> = []
    public private(set) var isBuying = false
    public private(set) var pending: Set<ShopItem> = []
    public var selectedPlan = ShopItem.proYearly
    public var error: TablyError?
    public var isManagingSubscription = false
    var simulation: StoreSimulation?
    private(set) var storeState = StoreState(entitlement: .none)
    @ObservationIgnored let defaults: UserDefaults
    @ObservationIgnored let now: @Sendable () -> Date
    @ObservationIgnored private let client: any StoreClient
    @ObservationIgnored private let scheduler: any NotificationScheduling
    @ObservationIgnored private var nextCheck: Task<Void, Never>?

    public init(
        client: any StoreClient = StoreKitClient(), defaults: UserDefaults = .standard,
        scheduler: any NotificationScheduling = SystemNotifications(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.client = client
        self.defaults = defaults
        self.scheduler = scheduler
        self.now = now
        simulation = .stored(in: defaults)
    }

    public var entitlement: Entitlement {
        simulation?.state(at: now()).entitlement ?? storeState.entitlement
    }

    public var subscription: ProSubscription? {
        if let simulation { return simulation.subscription }
        return storeState.subscription
    }

    public var isOnHold: Bool { subscription?.state == .inBillingRetry }
    public var isPending: Bool { !pending.isEmpty }

    public func start() async {
        await loadProducts()
        await refresh()
        for transaction in await client.unfinished() { await handle(transaction) }
        await withDiscardingTaskGroup { group in
            group.addTask { [client] in
                for await transaction in client.updates {
                    guard !Task.isCancelled else { return }
                    await self.handle(transaction)
                }
            }
            group.addTask { [client] in
                for await _ in client.statusUpdates {
                    guard !Task.isCancelled else { return }
                    await self.refresh()
                }
            }
        }
    }

    public func loadProducts() async {
        do {
            let loaded = try await client.products(for: ShopItem.allCases.map(\.id))
            products = Dictionary(
                loaded.compactMap { product in
                    ShopItem(rawValue: product.id).map { ($0, product) }
                },
                uniquingKeysWith: { first, _ in first })
            hasLoaded = !products.isEmpty
        } catch {
            self.error = .persistence(error.localizedDescription)
        }
        await refreshEligibility()
    }

    public func refresh() async {
        let state = await StoreState.load(from: client, now: now())
        storeState = state
        hasRefreshed = true
        await clearTrialReminderIfEnding(state.subscription)
        scheduleNextCheck(at: state.subscription?.accessEnds ?? state.entitlement.expires)
    }

    public func subscribe() async -> Bool {
        await buy(selectedPlan)
    }

    public func buy(_ item: ShopItem) async -> Bool {
        isBuying = true
        defer { isBuying = false }
        do {
            switch try await client.purchase(item.id) {
            case .success(let transaction):
                pending.remove(item)
                await handle(transaction)
                return true
            case .pending: pending.insert(item)
            case .cancelled: break
            }
        } catch {
            self.error = .persistence(error.localizedDescription)
        }
        return false
    }

    public func restore() async -> Bool {
        isBuying = true
        defer { isBuying = false }
        do {
            try await client.sync()
        } catch {
            self.error = .persistence(error.localizedDescription)
        }
        await refresh()
        await refreshEligibility()
        return entitlement.isActive
    }

    public func price(for item: ShopItem) -> String? {
        products[item]?.displayPrice
    }

    func handle(_ transaction: StoreTransaction) async {
        if let item = ShopItem(rawValue: transaction.productID) { pending.remove(item) }
        await remindBeforeTrialEnds(transaction)
        await client.finish(transaction)
        await refresh()
    }

    private func refreshEligibility() async {
        var eligible: Set<ShopItem> = []
        for plan in ShopCatalog.plans {
            if await client.isEligibleForIntroOffer(plan.id) { eligible.insert(plan) }
        }
        introEligible = eligible
    }

    private func scheduleNextCheck(at date: Date?) {
        nextCheck?.cancel()
        guard let date, date != .distantFuture else { return }
        let wait = date.timeIntervalSince(now()) + 1
        guard wait > 0, wait < 60 * 86_400 else { return }
        nextCheck = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            await self?.refresh()
        }
    }

    private func remindBeforeTrialEnds(_ transaction: StoreTransaction) async {
        guard transaction.isFreeTrial, let ends = transaction.expirationDate,
            ShopItem(rawValue: transaction.productID) != nil
        else { return }
        let fires = ends.addingTimeInterval(-TrialReminder.lead)
        guard fires > now() else { return }
        if await scheduler.status() == .notDetermined {
            _ = await scheduler.requestAuthorization()
        }
        guard await scheduler.status() == .allowed else { return }
        await scheduler.replace(prefix: TrialReminder.id, with: [TrialReminder.reminder(at: fires)])
    }

    private func clearTrialReminderIfEnding(_ subscription: ProSubscription?) async {
        guard let subscription, subscription.isFreeTrial,
            !subscription.willRenew || subscription.scheduledPlan != nil
        else { return }
        await scheduler.replace(prefix: TrialReminder.id, with: [])
    }
}

enum TrialReminder {
    static let id = "trial"
    static let lead: TimeInterval = 2 * 86_400

    static func reminder(at date: Date) -> Reminder {
        Reminder(
            id: id, title: String(appLocalized: "Your Tably Pro trial ends in 2 days"),
            body: String(
                appLocalized:
                    "Keep your saved posts, filters and themes, or cancel in your Apple Account before the charge."
            ),
            components: Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: date))
    }
}
