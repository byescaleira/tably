import Foundation

/// A TabNews session. `token` is the 96-char hex `session_id` cookie value
/// (also returned in the `POST /sessions` JSON body); the HTTP layer persists
/// it via `SessionTokenStore` and replays it as `Cookie: session_id=<token>`.
public struct Session: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let token: String
    public let expiresAt: Date
    public let createdAt: Date
    public let updatedAt: Date

    public init(id: UUID, token: String, expiresAt: Date, createdAt: Date, updatedAt: Date) {
        self.id = id
        self.token = token
        self.expiresAt = expiresAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}