import Foundation
import StoreKit
import StoreKitTest

@MainActor
final class StoreKitFixture {
    static let monthly = "tably.pro.monthly"
    static let yearly = "tably.pro.yearly"

    let session: SKTestSession

    init() throws {
        if let url = Bundle.main.url(forResource: "Tably", withExtension: "storekit") {
            session = try SKTestSession(contentsOf: url)
        } else {
            session = try SKTestSession(configurationFileNamed: "Tably")
        }
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    func plans() async throws -> [String: Product] {
        var products = try await Product.products(for: [Self.monthly, Self.yearly])
        for _ in 0..<20 where products.count < 2 {
            try await Task.sleep(for: .milliseconds(250))
            products = try await Product.products(for: [Self.monthly, Self.yearly])
        }
        return Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
    }
}
