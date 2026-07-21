import Foundation
import TablyDomain

/// Presentation projection of a ``Content`` for the feed list. The reducer maps
/// raw domain content into this flat, UI-facing shape so views never touch
/// ``Content`` directly (and the reducer stays a pure value transform).
public struct FeedItem: Sendable, Hashable, Identifiable {
    public let id: UUID
    public let title: String
    public let ownerUsername: String
    public let slug: String
    public let tabcoins: Int
    public let commentCount: Int

    public init(content: Content) {
        self.id = content.id
        self.slug = content.slug
        // TabNews posts may have no title (a reply, or a `pitch`); fall back to a
        // body excerpt so the row always has something to show.
        self.title = content.title ?? String(content.body.prefix(80))
        self.ownerUsername = content.ownerUsername
        self.tabcoins = content.tabcoins
        self.commentCount = content.childrenDeepCount
    }
}