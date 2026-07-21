import Foundation
import SwiftData
import Nebula
import TablyDomain

/// SwiftData-backed `ContentCacheStore` — the offline fallback for content
/// lists, complementing Nebula's HTTP cache (TTL/SWR freshness).
///
/// Implemented as an `actor` owning a single `ModelContext`. The context is
/// actor-isolated, so all SwiftData access happens on one executor — the
/// correct SwiftData concurrency pattern. The store reads/writes ``CachedContent``
/// rows internally and returns Sendable ``Content`` values (mapped before
/// crossing the actor boundary), so the `ContentCacheStore: Sendable` contract
/// holds. Features never see this type; the service layer consults it as an
/// offline fallback.
public actor SwiftDataContentCache: ContentCacheStore {
    private let context: ModelContext

    /// Creates a cache store backed by the given container.
    public init(container: ModelContainer) {
        self.context = ModelContext(container)
    }

    // MARK: ContentCacheStore

    public func cachedContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?)? {
        let rows = fetchRows(strategy: query.strategy.rawValue, page: query.page, perPage: query.perPage)
        guard !rows.isEmpty else { return nil }
        let items = rows.sorted { $0.createdAt < $1.createdAt }.map(\.asContent)
        let pagination = rows.first?.asPagination
        return (items, pagination)
    }

    public func storeContents(_ items: [Content], pagination: Pagination?, for query: ListContentsQuery) async throws(NebulaError) {
        // Replace the page atomically: delete the prior rows for this cache key,
        // then insert the fresh set. `fetchedAt` is shared across the batch.
        let now = fetchingNow()
        for row in fetchRows(strategy: query.strategy.rawValue, page: query.page, perPage: query.perPage) {
            context.delete(row)
        }
        for item in items {
            context.insert(CachedContent.from(item, pagination: pagination, query: query, fetchedAt: now))
        }
        try save()
    }

    public func invalidateContents() async throws(NebulaError) {
        let descriptor = FetchDescriptor<CachedContent>()
        let all = (try? context.fetch(descriptor)) ?? []
        for row in all { context.delete(row) }
        try save()
    }

    // MARK: Private

    /// Fetches the cache rows matching a `(strategy, page, perPage)` key.
    /// Filters in memory to avoid `#Predicate` pitfalls with optionals — the
    /// cache is small and this is an offline-only path.
    private func fetchRows(strategy: String, page: Int, perPage: Int) -> [CachedContent] {
        let descriptor = FetchDescriptor<CachedContent>()
        let all = (try? context.fetch(descriptor)) ?? []
        return all.filter { $0.strategy == strategy && $0.page == page && $0.perPage == perPage }
    }

    /// Persists pending changes, wrapping SwiftData failures into `NebulaError`.
    private func save() throws(NebulaError) {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw TablyInfraError.wrap(
                error,
                domain: TablyInfraErrorDomain.storage,
                kind: .unknown,
                message: "Falha ao gravar o cache de conteúdos."
            )
        }
    }

    /// A fixed "now" used as `fetchedAt` for a batch. Centralized so a future
    /// test-injected clock can replace it.
    private func fetchingNow() -> Date { Date() }
}