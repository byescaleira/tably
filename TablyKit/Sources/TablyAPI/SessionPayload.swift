import Foundation

public struct SessionPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let token: String?
    public let expiresAt: Date?
    public let createdAt: Date?
    public let updatedAt: Date?
}
