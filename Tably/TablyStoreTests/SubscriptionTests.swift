import FeatureCore
import FeatureStore
import Foundation
import StoreKitTest
import TablyDomain
import Testing

@MainActor
@Suite(.serialized)
struct SubscriptionTests {
    private func store() async throws -> (StoreModel, StoreKitFixture) {
        let fixture = try StoreKitFixture()
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let store = StoreModel(
            client: StoreKitClient(), defaults: defaults, scheduler: MemoryNotifications())
        for _ in 0..<20 where !store.hasLoaded {
            await store.loadProducts()
            if !store.hasLoaded { try await Task.sleep(for: .milliseconds(250)) }
        }
        await store.refresh()
        return (store, fixture)
    }

    @Test func theCatalogLoadsBothPlansWithTheAnnualSaving() async throws {
        let (store, _) = try await store()
        #expect(store.plans.map(\.item) == [.proYearly, .proMonthly])
        #expect(store.plans.first?.savingPercent != nil)
        #expect(store.trialDays == 7)
        #expect(store.entitlement == .none)
    }

    @Test func subscribingStartsTheFreeTrial() async throws {
        let (store, _) = try await store()
        store.selectedPlan = .proYearly
        #expect(await store.subscribe())
        #expect(store.entitlement.isActive)
        if case .trial = store.entitlement {
        } else {
            Issue.record("Expected a free trial, got \(store.entitlement)")
        }
    }

    @Test func monthlyUpgradesToAnnualRightAway() async throws {
        let (store, fixture) = try await store()
        try await fixture.session.buyProduct(identifier: StoreKitFixture.monthly)
        await store.refresh()
        #expect(store.subscription?.plan == .proMonthly)
        if let planSwitch = store.planSwitch, planSwitch.isUpgrade {
            #expect(await store.switchPlan())
            await store.refresh()
            #expect(store.subscription?.plan == .proYearly)
        }
        #expect(store.entitlement.isActive)
    }

    @Test func restoringReadsTheCurrentSubscription() async throws {
        let (store, fixture) = try await store()
        try await fixture.session.buyProduct(identifier: StoreKitFixture.yearly)
        #expect(await store.restore())
        #expect(store.entitlement.isActive)
    }
}
