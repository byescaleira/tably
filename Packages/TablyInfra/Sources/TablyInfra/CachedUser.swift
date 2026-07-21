import Foundation
import SwiftData
import TablyDomain

/// SwiftData mirror of ``User`` for the offline user cache. `features` is a
/// `[String]` (SwiftData stores arrays of primitives natively). The TabNews
/// `description` field is stored as `bio` — the `@Model` macro forbids a stored
/// property named `description` (it would clash with
/// `CustomStringConvertible.description`). Like ``CachedContent``, this is the
/// persistence shape; the cache returns the Sendable ``User`` value type across
/// the actor boundary.
@Model
public final class CachedUser {
    @Attribute(.unique) public var id: UUID
    public var username: String
    public var email: String?
    /// The TabNews `description` field (renamed — `@Model` disallows `description`).
    public var bio: String
    public var notifications: Bool?
    public var features: [String]
    public var tabcoins: Int
    public var tabcash: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var fetchedAt: Date

    public init(
        id: UUID,
        username: String,
        email: String?,
        bio: String,
        notifications: Bool?,
        features: [String],
        tabcoins: Int,
        tabcash: Int,
        createdAt: Date,
        updatedAt: Date,
        fetchedAt: Date
    ) {
        self.id = id
        self.username = username
        self.email = email
        self.bio = bio
        self.notifications = notifications
        self.features = features
        self.tabcoins = tabcoins
        self.tabcash = tabcash
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.fetchedAt = fetchedAt
    }

    /// Builds a cache row from a domain ``User``.
    static func from(_ user: User, fetchedAt: Date) -> CachedUser {
        CachedUser(
            id: user.id,
            username: user.username,
            email: user.email,
            bio: user.description,
            notifications: user.notifications,
            features: user.features,
            tabcoins: user.tabcoins,
            tabcash: user.tabcash,
            createdAt: user.createdAt,
            updatedAt: user.updatedAt,
            fetchedAt: fetchedAt
        )
    }

    /// Reconstructs the domain ``User`` value.
    var asUser: User {
        User(
            id: id,
            username: username,
            email: email,
            description: bio,
            notifications: notifications,
            features: features,
            tabcoins: tabcoins,
            tabcash: tabcash,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}