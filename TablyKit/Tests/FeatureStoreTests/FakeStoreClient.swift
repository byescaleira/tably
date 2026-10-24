import Foundation
import TablyDomain

@testable import FeatureStore

@MainActor
final class FakeStoreClient: StoreClient, @unchecked Sendable {
    var catalog = [
        StoreProduct(
            id: ShopItem.proMonthly.id, displayPrice: "R$ 14,90", price: 14.90, period: .month,
            trialDays: 7),
        StoreProduct(
            id: ShopItem.proYearly.id, displayPrice: "R$ 99,90", price: 99.90, period: .year,
            trialDays: 7),
    ]
    var eligible: Set<String> = Set(ShopItem.allCases.map(\.id))
    var entitlements: [StoreTransaction] = []
    var statuses: [ProSubscription] = []
    var latestByProduct: [String: StoreTransaction] = [:]
    var waiting: [StoreTransaction] = []
    var finished: [UInt64] = []
    var next: StorePurchase = .cancelled
    var synced = false
    nonisolated let updates: AsyncStream<StoreTransaction>
    nonisolated let statusUpdates: AsyncStream<Void>
    private let continuation: AsyncStream<StoreTransaction>.Continuation

    init() {
        (updates, continuation) = AsyncStream.makeStream()
        statusUpdates = AsyncStream { $0.finish() }
    }

    func deliver(_ transaction: StoreTransaction) {
        latestByProduct[transaction.productID] = transaction
        entitlements.append(transaction)
    }

    func products(for ids: [String]) async throws -> [StoreProduct] {
        catalog.filter { ids.contains($0.id) }
    }

    func isEligibleForIntroOffer(_ id: String) async -> Bool { eligible.contains(id) }

    func purchase(_ id: String) async throws -> StorePurchase {
        if case .success(let transaction) = next { deliver(transaction) }
        return next
    }

    func currentEntitlements() async -> [StoreTransaction] { entitlements }

    func latest(for id: String) async -> StoreTransaction? { latestByProduct[id] }

    func subscriptionStatuses() async -> [ProSubscription] { statuses }

    func unfinished() async -> [StoreTransaction] { waiting }

    func finish(_ transaction: StoreTransaction) async {
        finished.append(transaction.id)
        waiting.removeAll { $0.id == transaction.id }
    }

    func sync() async throws { synced = true }
}
