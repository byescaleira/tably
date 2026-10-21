import Foundation

public enum TabcoinsTransaction: String, Encodable, Sendable {
    case credit, debit
}

struct TabcoinsBody: Encodable, Sendable {
    let transactionType: TabcoinsTransaction
}
