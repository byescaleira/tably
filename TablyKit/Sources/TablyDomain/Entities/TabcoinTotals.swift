import Foundation

public struct TabcoinTotals: Hashable, Sendable, Codable {
    public var balance: Int
    public var credit: Int
    public var debit: Int

    public init(balance: Int = 0, credit: Int = 0, debit: Int = 0) {
        self.balance = balance
        self.credit = credit
        self.debit = debit
    }
}
