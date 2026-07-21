import Foundation

/// Feed ordering for `GET /contents` (`?strategy=`).
public enum Strategy: String, Codable, Sendable, CaseIterable {
    case new
    case old
    case relevant
}

/// TabCoin vote direction for `POST /contents/[username]/[slug]/tabcoins`.
public enum TransactionType: String, Codable, Sendable, CaseIterable {
    case credit
    case debit
}

/// Query for `GET /contents` (flat list). Defaults match TabNews defaults:
/// page 1, 30 per page, `relevant` strategy.
public struct ListContentsQuery: Sendable, Hashable {
    public var page: Int
    public var perPage: Int
    public var strategy: Strategy
    public var withRoot: Bool?
    public var withChildren: Bool?

    public init(page: Int = 1, perPage: Int = 30, strategy: Strategy = .relevant, withRoot: Bool? = nil, withChildren: Bool? = nil) {
        self.page = page
        self.perPage = perPage
        self.strategy = strategy
        self.withRoot = withRoot
        self.withChildren = withChildren
    }
}

/// Body of `POST /contents`. `contentType` encodes as `content_type` and is
/// mapped server-side to the `type` column. `parentId` makes a reply.
public struct CreateContentBody: Codable, Sendable, Hashable {
    public var parentId: UUID?
    public var slug: String?
    public var title: String?
    public var body: String
    public var status: ContentStatus?
    public var contentType: ContentType?
    public var sourceUrl: String?

    public init(
        parentId: UUID? = nil,
        slug: String? = nil,
        title: String? = nil,
        body: String,
        status: ContentStatus? = nil,
        contentType: ContentType? = nil,
        sourceUrl: String? = nil
    ) {
        self.parentId = parentId
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.contentType = contentType
        self.sourceUrl = sourceUrl
    }
}

/// Body of `PATCH /contents/[username]/[slug]`.
public struct UpdateContentBody: Codable, Sendable, Hashable {
    public var slug: String?
    public var title: String?
    public var body: String?
    public var status: ContentStatus?
    public var sourceUrl: String?

    public init(slug: String? = nil, title: String? = nil, body: String? = nil, status: ContentStatus? = nil, sourceUrl: String? = nil) {
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.sourceUrl = sourceUrl
    }
}

/// Result of a TabCoin vote (`POST /contents/.../tabcoins`).
public struct TabCoinVoteResult: Codable, Sendable, Hashable {
    public let tabcoins: Int
    public let tabcoinsCredit: Int
    public let tabcoinsDebit: Int

    public init(tabcoins: Int, tabcoinsCredit: Int, tabcoinsDebit: Int) {
        self.tabcoins = tabcoins
        self.tabcoinsCredit = tabcoinsCredit
        self.tabcoinsDebit = tabcoinsDebit
    }
}