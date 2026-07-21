import Foundation

/// A TabNews user. `email` and `notifications` are only present on the
/// authenticated user's own record (`GET /user`, `PATCH /users/[username]`
/// with `read:user:self`); they are `nil` for public profiles.
public struct User: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let username: String
    public var email: String?
    public var description: String
    public var notifications: Bool?
    public let features: [String]
    public let tabcoins: Int
    public let tabcash: Int
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        username: String,
        email: String? = nil,
        description: String,
        notifications: Bool? = nil,
        features: [String],
        tabcoins: Int,
        tabcash: Int,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.username = username
        self.email = email
        self.description = description
        self.notifications = notifications
        self.features = features
        self.tabcoins = tabcoins
        self.tabcash = tabcash
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// Body of `PATCH /users/[username]`. All fields optional; `password` is
/// force-deleted server-side, `email` change triggers a confirmation email.
public struct UpdateUserBody: Codable, Sendable, Hashable {
    public var username: String?
    public var email: String?
    public var password: String?
    public var description: String?
    public var notifications: Bool?

    public init(
        username: String? = nil,
        email: String? = nil,
        password: String? = nil,
        description: String? = nil,
        notifications: Bool? = nil
    ) {
        self.username = username
        self.email = email
        self.password = password
        self.description = description
        self.notifications = notifications
    }
}

/// `ban:nuke` admin action (`PATCH /users/[username]` with `ban_type`).
public enum BanType: String, Codable, Sendable, CaseIterable {
    case nuke
}