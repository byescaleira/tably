import Foundation

public struct TokenPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let used: Bool?
    public let expiresAt: Date?
    public let createdAt: Date?
    public let updatedAt: Date?
}
