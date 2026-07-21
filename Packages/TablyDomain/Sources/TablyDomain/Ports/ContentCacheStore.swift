import Foundation
@_exported import Nebula

/// Structured offline cache for content lists, implemented in `TablyInfra`
/// on top of SwiftData. Complements Nebula's HTTP cache (TTL/SWR freshness):
/// this store serves last-known lists when the network is unavailable and
/// powers offline search/dedup. Features never touch it directly — the
/// service layer consults it as an offline fallback.
public protocol ContentCacheStore: Sendable {
    func cachedContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?)?
    func storeContents(_ items: [Content], pagination: Pagination?, for query: ListContentsQuery) async throws(NebulaError)
    func invalidateContents() async throws(NebulaError)
}