import Foundation
import SwiftData
import TablyDomain

/// SwiftData mirror of ``Content`` for the offline content cache.
///
/// Enum fields (`status`, `type`) are stored as their `String` raw values to
/// sidestep SwiftData's `Codable`-enum storage quirks and keep the schema
/// portable across all 5 platforms. Pagination metadata
/// (`totalRows`/`lastPage`/`nextPage`/`previousPage`) is denormalized onto every
/// row of a page — all rows of a given `(strategy, page, perPage)` share the
/// same pagination, so the cache reconstructs it from any row.
@Model
public final class CachedContent {
    @Attribute(.unique) public var id: UUID
    public var ownerId: UUID
    public var parentId: UUID?
    public var slug: String
    public var title: String?
    public var body: String
    public var status: String
    public var type: String
    public var sourceUrl: String?
    public var publishedAt: Date?
    public var deletedAt: Date?
    public var ownerUsername: String
    public var tabcoins: Int
    public var tabcoinsCredit: Int
    public var tabcoinsDebit: Int
    public var childrenDeepCount: Int
    public var createdAt: Date
    public var updatedAt: Date

    // MARK: Cache metadata
    /// When this row was written (for `s-maxage`-style invalidation).
    public var fetchedAt: Date
    /// `ListContentsQuery.strategy.rawValue` — the cache key dimension.
    public var strategy: String
    /// `ListContentsQuery.page` — the cache key dimension.
    public var page: Int
    /// `ListContentsQuery.perPage` — the cache key dimension.
    public var perPage: Int

    // MARK: Denormalized pagination (shared by every row of a page)
    public var totalRows: Int
    public var lastPage: Int
    public var nextPage: Int?
    public var previousPage: Int?

    public init(
        id: UUID,
        ownerId: UUID,
        parentId: UUID?,
        slug: String,
        title: String?,
        body: String,
        status: String,
        type: String,
        sourceUrl: String?,
        publishedAt: Date?,
        deletedAt: Date?,
        ownerUsername: String,
        tabcoins: Int,
        tabcoinsCredit: Int,
        tabcoinsDebit: Int,
        childrenDeepCount: Int,
        createdAt: Date,
        updatedAt: Date,
        fetchedAt: Date,
        strategy: String,
        page: Int,
        perPage: Int,
        totalRows: Int,
        lastPage: Int,
        nextPage: Int?,
        previousPage: Int?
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
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.fetchedAt = fetchedAt
        self.strategy = strategy
        self.page = page
        self.perPage = perPage
        self.totalRows = totalRows
        self.lastPage = lastPage
        self.nextPage = nextPage
        self.previousPage = previousPage
    }

    // MARK: Domain ↔ cache mapping

    /// Builds a cache row from a domain ``Content`` plus cache metadata.
    static func from(
        _ content: Content,
        pagination: Pagination?,
        query: ListContentsQuery,
        fetchedAt: Date
    ) -> CachedContent {
        CachedContent(
            id: content.id,
            ownerId: content.ownerId,
            parentId: content.parentId,
            slug: content.slug,
            title: content.title,
            body: content.body,
            status: content.status.rawValue,
            type: content.type.rawValue,
            sourceUrl: content.sourceUrl,
            publishedAt: content.publishedAt,
            deletedAt: content.deletedAt,
            ownerUsername: content.ownerUsername,
            tabcoins: content.tabcoins,
            tabcoinsCredit: content.tabcoinsCredit,
            tabcoinsDebit: content.tabcoinsDebit,
            childrenDeepCount: content.childrenDeepCount,
            createdAt: content.createdAt,
            updatedAt: content.updatedAt,
            fetchedAt: fetchedAt,
            strategy: query.strategy.rawValue,
            page: query.page,
            perPage: query.perPage,
            totalRows: pagination?.totalRows ?? 0,
            lastPage: pagination?.lastPage ?? query.page,
            nextPage: pagination?.nextPage,
            previousPage: pagination?.previousPage
        )
    }

    /// Reconstructs the domain ``Content`` value (a Sendable value type safe to
    /// return across the actor boundary).
    var asContent: Content {
        Content(
            id: id,
            ownerId: ownerId,
            parentId: parentId,
            slug: slug,
            title: title,
            body: body,
            status: ContentStatus(rawValue: status) ?? .draft,
            type: ContentType(rawValue: type) ?? .content,
            sourceUrl: sourceUrl,
            publishedAt: publishedAt,
            deletedAt: deletedAt,
            ownerUsername: ownerUsername,
            tabcoins: tabcoins,
            tabcoinsCredit: tabcoinsCredit,
            tabcoinsDebit: tabcoinsDebit,
            childrenDeepCount: childrenDeepCount,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }

    /// Reconstructs the page's ``Pagination`` from the denormalized fields.
    var asPagination: Pagination? {
        // A page that was stored without pagination (e.g. a single-item fetch)
        // has `totalRows == 0` and no next/prev — treat that as "no pagination".
        guard totalRows > 0 || nextPage != nil || previousPage != nil else { return nil }
        return Pagination(
            currentPage: page,
            perPage: perPage,
            totalRows: totalRows,
            lastPage: lastPage,
            nextPage: nextPage,
            previousPage: previousPage
        )
    }
}