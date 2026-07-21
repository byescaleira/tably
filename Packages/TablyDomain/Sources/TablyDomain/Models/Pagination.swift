import Foundation

/// Offset pagination parsed from the `Link` + `X-Pagination-Total-Rows`
/// response headers (not a JSON body). Built by the networking layer.
public struct Pagination: Sendable, Hashable {
    public let currentPage: Int
    public let perPage: Int
    public let totalRows: Int
    public let lastPage: Int
    public let nextPage: Int?
    public let previousPage: Int?

    public init(currentPage: Int, perPage: Int, totalRows: Int, lastPage: Int, nextPage: Int?, previousPage: Int?) {
        self.currentPage = currentPage
        self.perPage = perPage
        self.totalRows = totalRows
        self.lastPage = lastPage
        self.nextPage = nextPage
        self.previousPage = previousPage
    }

    public var hasMore: Bool { nextPage != nil }
}