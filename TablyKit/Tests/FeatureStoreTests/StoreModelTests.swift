import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureStore

@MainActor
struct StoreModelTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_792_587_605)
    private let notifications = MemoryNotifications()

    private func store(_ client: FakeStoreClient = FakeStoreClient()) async throws -> StoreModel {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let store = StoreModel(
            client: client, defaults: defaults, scheduler: notifications, now: { Self.now })
        await store.loadProducts()
        await store.refresh()
        return store
    }

    private func days(_ count: Double) -> Date { Self.now.addingTimeInterval(count * 86_400) }

    @Test func plansLoadWithTheAnnualFirstAndItsSaving() async throws {
        let store = try await store()
        #expect(store.hasLoaded)
        #expect(store.hasRefreshed)
        #expect(store.entitlement == .none)
        #expect(store.plans.map(\.item) == [.proYearly, .proMonthly])
        #expect(store.plans.first?.savingPercent == 44)
        #expect(store.trialDays == 7)
        #expect(store.subscribeTitle == "Start 7-day free trial")
        #expect(store.canSubscribe)
    }

    @Test func aTrialPurchaseUnlocksProAndRemindsTwoDaysBefore() async throws {
        let client = FakeStoreClient()
        let store = try await store(client)
        client.next = .success(
            StoreTransaction(
                id: 1, productID: ShopItem.proYearly.id, purchaseDate: Self.now,
                expirationDate: days(7), isFreeTrial: true))
        #expect(await store.subscribe())
        #expect(store.entitlement == .trial(expires: days(7)))
        #expect(client.finished == [1])
        #expect(notifications.scheduled.map(\.id) == ["trial"])
        #expect(!store.canSubscribe)
    }

    @Test func pendingAndCancelledPurchasesKeepTheFreePlan() async throws {
        let client = FakeStoreClient()
        let store = try await store(client)
        client.next = .pending
        #expect(!(await store.subscribe()))
        #expect(store.isPending)
        #expect(store.pendingText != nil)
        client.next = .cancelled
        #expect(!(await store.buy(.proMonthly)))
        #expect(store.entitlement == .none)
    }

    @Test func graceKeepsProAndBillingRetryPutsItOnHold() async throws {
        let client = FakeStoreClient()
        client.statuses = [
            ProSubscription(
                state: .inGracePeriod, plan: .proYearly, expirationDate: days(-2),
                gracePeriodEnd: days(5))
        ]
        let store = try await store(client)
        #expect(store.entitlement.isActive)
        #expect(store.paymentNotice != nil)
        client.statuses = [
            ProSubscription(state: .inBillingRetry, plan: .proYearly, expirationDate: days(-2))
        ]
        await store.refresh()
        #expect(!store.entitlement.isActive)
        #expect(store.isOnHold)
        #expect(store.planTitle == "On Hold")
        #expect(!store.canSubscribe)
        #expect(store.trialDays == nil)
    }

    @Test func aLateRenewalKeepsProForADay() async throws {
        let client = FakeStoreClient()
        client.statuses = [
            ProSubscription(state: .subscribed, plan: .proMonthly, expirationDate: days(-0.5))
        ]
        let store = try await store(client)
        #expect(store.entitlement.isActive)
        client.statuses = [
            ProSubscription(
                state: .subscribed, plan: .proMonthly, willRenew: false,
                expirationDate: days(-0.5))
        ]
        await store.refresh()
        #expect(!store.entitlement.isActive)
        #expect(store.entitlement == .expired(days(-0.5)))
    }

    @Test func monthlyCanUpgradeAndAnnualCanDowngradeOnRenewal() async throws {
        let client = FakeStoreClient()
        client.statuses = [
            ProSubscription(state: .subscribed, plan: .proMonthly, expirationDate: days(20))
        ]
        let store = try await store(client)
        let upgrade = try #require(store.planSwitch)
        #expect(upgrade.target == .proYearly)
        #expect(upgrade.isUpgrade)
        client.statuses = [
            ProSubscription(state: .subscribed, plan: .proYearly, expirationDate: days(200))
        ]
        await store.refresh()
        let downgrade = try #require(store.planSwitch)
        #expect(downgrade.target == .proMonthly)
        #expect(!downgrade.isUpgrade)
        client.statuses = [
            ProSubscription(
                state: .subscribed, plan: .proYearly, renewalPlan: .proMonthly,
                expirationDate: days(200))
        ]
        await store.refresh()
        #expect(store.planSwitch == nil)
        #expect(store.planDetail?.hasPrefix("Switches to Monthly") == true)
    }

    @Test func aTrialOrRenewalOffCannotSwitchAndTheTrialReminderLeaves() async throws {
        let client = FakeStoreClient()
        let store = try await store(client)
        client.next = .success(
            StoreTransaction(
                id: 2, productID: ShopItem.proYearly.id, expirationDate: days(7),
                isFreeTrial: true))
        _ = await store.subscribe()
        #expect(notifications.scheduled.count == 1)
        client.statuses = [
            ProSubscription(
                state: .subscribed, plan: .proYearly, willRenew: false, expirationDate: days(7),
                isFreeTrial: true)
        ]
        await store.refresh()
        #expect(store.planSwitch == nil)
        #expect(notifications.scheduled.isEmpty)
        client.statuses = [
            ProSubscription(
                state: .subscribed, plan: .proYearly, willRenew: false, expirationDate: days(30))
        ]
        await store.refresh()
        #expect(store.planSwitch == nil)
        #expect(store.renewalNotice != nil)
    }

    @Test func refundsAndExpiryEndPro() async throws {
        let client = FakeStoreClient()
        let refunded = StoreTransaction(
            id: 3, productID: ShopItem.proMonthly.id, expirationDate: days(20),
            revocationDate: days(-1))
        client.entitlements = [refunded]
        client.latestByProduct[ShopItem.proMonthly.id] = refunded
        let store = try await store(client)
        #expect(store.entitlement == .expired(days(-1)))
        client.statuses = [
            ProSubscription(state: .revoked, plan: .proMonthly, expirationDate: days(-1))
        ]
        await store.refresh()
        #expect(store.planTitle == "Expired")
        #expect(store.canSubscribe)
    }

    @Test func restoreSyncsAndReadsTheState() async throws {
        let client = FakeStoreClient()
        let store = try await store(client)
        client.statuses = [
            ProSubscription(state: .subscribed, plan: .proYearly, expirationDate: days(100))
        ]
        #expect(await store.restore())
        #expect(client.synced)
        #expect(store.entitlement == .active(expires: days(100)))
    }

    @Test func theOfferShowsAtMostOnceAWeekAndNeverToPro() async throws {
        let client = FakeStoreClient()
        let store = try await store(client)
        #expect(store.isPaywallOfferDue())
        store.markPaywallOffered()
        #expect(!store.isPaywallOfferDue())
        client.statuses = [
            ProSubscription(state: .subscribed, plan: .proYearly, expirationDate: days(100))
        ]
        await store.refresh()
        #expect(!store.isPaywallOfferDue())
    }

    @Test func theRuleOutsideTheWindowMatches() async throws {
        let client = FakeStoreClient()
        client.statuses = [
            ProSubscription(
                state: .inGracePeriod, plan: .proYearly, expirationDate: days(-2),
                gracePeriodEnd: days(5))
        ]
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        #expect(
            await ProRule.isPro(isEnforced: true, client: client, defaults: defaults, now: Self.now)
        )
        #expect(
            await ProRule.isPro(
                isEnforced: false, client: FakeStoreClient(), defaults: defaults, now: Self.now))
        #expect(
            !(await ProRule.isPro(
                isEnforced: true, client: FakeStoreClient(), defaults: defaults, now: Self.now)))
    }

    @Test func everySimulatedPlanMatchesTheRealRules() async throws {
        let store = try await store()
        store.simulatedPlan = .pro
        #expect(store.entitlement.isActive)
        #expect(store.planSwitch?.target == .proYearly)
        store.simulatedPlan = .billingRetry
        #expect(store.isOnHold)
        #expect(!store.entitlement.isActive)
        store.simulatedPlan = .gracePeriod
        #expect(store.entitlement.isActive)
        #expect(store.paymentNotice != nil)
        store.simulatedPlan = .renewalOff
        #expect(store.renewalNotice != nil)
        store.simulatedPlan = .downgradeScheduled
        #expect(store.planSwitch == nil)
        store.simulatedPlan = .free
        #expect(store.entitlement == .none)
        #expect(StoreOverride.entitlement(in: store.defaults, now: Self.now) == Entitlement.none)
        store.simulatedPlan = .real
        #expect(!store.isSimulating)
    }
}
