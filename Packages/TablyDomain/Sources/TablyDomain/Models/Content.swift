import Foundation

/// Status of a TabNews content (DB enum, verbatim from `status` column).
public enum ContentStatus: String, Codable, Sendable, CaseIterable {
    case draft
    case published
    case deleted
    case firewall
}

/// Content type (DB enum). The API validator accepts `content`/`ad` on write,
/// but responses may carry the legacy `pitch` value, so all three decode.
public enum ContentType: String, Codable, Sendable, CaseIterable {
    case content
    case pitch
    case ad
}

/// `mode` of `DELETE /contents/[username]/[slug]` — soft delete vs. cascade.
public enum ContentDeleteMode: String, Codable, Sendable, CaseIterable {
    case delete
    case deleteFurther = "delete_further"
}

/// A TabNews content (post or reply). Mirrors the `/contents` JSON shape
/// (snake_case → camelCase is handled by the decoder, not here).
///
/// `children` is only populated by tree endpoints (`/contents/.../children`,
/// `/contents` with `with_children`); it is `nil` for flat list responses.
public struct Content: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let ownerId: UUID
    public let parentId: UUID?
    public let slug: String
    public let title: String?
    public let body: String
    public let status: ContentStatus
    public let type: ContentType
    public let sourceUrl: String?
    public let publishedAt: Date?
    public let deletedAt: Date?
    public let ownerUsername: String
    public let tabcoins: Int
    public let tabcoinsCredit: Int
    public let tabcoinsDebit: Int
    public let childrenDeepCount: Int
    public var children: [Content]?
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        ownerId: UUID,
        parentId: UUID? = nil,
        slug: String,
        title: String? = nil,
        body: String,
        status: ContentStatus,
        type: ContentType,
        sourceUrl: String? = nil,
        publishedAt: Date? = nil,
        deletedAt: Date? = nil,
        ownerUsername: String,
        tabcoins: Int,
        tabcoinsCredit: Int,
        tabcoinsDebit: Int,
        childrenDeepCount: Int,
        children: [Content]? = nil,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.ownerId = ownerId
        self.parentId = parentId
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.type = type
        self.sourceUrl = sourceUrl
        self.publishedAt = publishedAt
        self.deletedAt = deletedAt
        self.ownerUsername = ownerUsername
        self.tabcoins = tabcoins
        self.tabcoinsCredit = tabcoinsCredit
        self.tabcoinsDebit = tabcoinsDebit
        self.childrenDeepCount = childrenDeepCount
        self.children = children
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}