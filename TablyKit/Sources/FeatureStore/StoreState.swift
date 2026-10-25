import Foundation
import TablyDomain

public struct StoreState: Equatable, Sendable {
    public var entitlement: Entitlement
    public var subscription: ProSubscription?

    public init(entitlement: Entitlement, subscription: ProSubscription? = nil) {
        self.entitlement = entitlement
        self.subscription = subscription
    }

    public static func load(from client: any StoreClient, now: Date) async -> StoreState {
        let statuses = await client.subscriptionStatuses()
        if let subscription = current(statuses, now: now) {
            return StoreState(
                entitlement: subscription.entitlement(at: now), subscription: subscription)
        }
        var plan: StoreTransaction?
        for transaction in await client.currentEntitlements() {
            guard transaction.revocationDate == nil, !transaction.isUpgraded,
                ShopItem(rawValue: transaction.productID) != nil,
                transaction.expiration > (plan?.expiration ?? .distantPast)
            else { continue }
            plan = transaction
        }
        if let plan {
            let entitlement: Entitlement =
                plan.isFreeTrial
                ? .trial(expires: plan.expiration) : .active(expires: plan.expiration)
            return StoreState(entitlement: entitlement)
        }
        return StoreState(entitlement: await lapsed(client, now: now))
    }

    static func current(_ statuses: [ProSubscription], now: Date) -> ProSubscription? {
        if let granting = statuses.first(where: { $0.grantsPro(at: now) }) { return granting }
        return statuses.max {
            ($0.expirationDate ?? .distantPast) < ($1.expirationDate ?? .distantPast)
        }
    }

    private static func lapsed(_ client: any StoreClient, now: Date) async -> Entitlement {
        var latest: Date?
        for plan in ShopCatalog.plans {
            guard let transaction = await client.latest(for: plan.id) else { continue }
            let ended = transaction.revocationDate ?? transaction.expirationDate
            guard let ended, ended <= now else { continue }
            latest = max(latest ?? .distantPast, ended)
        }
        return latest.map(Entitlement.expired) ?? .none
    }
}

@MainActor
public enum ProRule {
    public static func isPro(
        isEnforced: Bool, client: any StoreClient = StoreKitClient(),
        defaults: UserDefaults = .standard, now: Date = .now
    ) async -> Bool {
        guard isEnforced else { return true }
        if let simulated = StoreOverride.entitlement(in: defaults, now: now) {
            return simulated.isActive
        }
        return await StoreState.load(from: client, now: now).entitlement.isActive
    }
}
