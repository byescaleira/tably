import Foundation

/// A single-use TabNews token (activation / email-confirmation / recovery).
/// Fake/generated tokens carry no `id`; persisted tokens do.
public struct Token: Codable, Sendable, Hashable {
    public let id: UUID?
    public let used: Bool
    public let expiresAt: Date
    public let createdAt: Date
    public let updatedAt: Date

    public init(id: UUID?, used: Bool, expiresAt: Date, createdAt: Date, updatedAt: Date) {
        self.id = id
        self.used = used
        self.expiresAt = expiresAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}