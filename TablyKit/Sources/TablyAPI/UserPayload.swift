import Foundation

public struct UserPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let username: String?
    public let email: String?
    public let description: String?
    public let notifications: Bool?
    public let features: [UserFeature]?
    public let tabcoins: Int?
    public let tabcash: Int?
    public let createdAt: Date?
    public let updatedAt: Date?
}
