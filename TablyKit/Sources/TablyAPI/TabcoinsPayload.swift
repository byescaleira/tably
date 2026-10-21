import Foundation

public struct TabcoinsPayload: Decodable, Equatable, Sendable {
    public let tabcoins: Int?
    public let tabcoinsCredit: Int?
    public let tabcoinsDebit: Int?
}
