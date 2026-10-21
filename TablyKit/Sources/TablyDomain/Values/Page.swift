import Foundation

public struct Page<Item: Hashable & Sendable>: Hashable, Sendable {
    public enum Source: Hashable, Sendable {
        case network
        case cache(Date)
    }

    public var items: [Item]
    public var page: Int
    public var nextPage: Int?
    public var totalCount: Int?
    public var source: Source

    public init(
        items: [Item], page: Int, nextPage: Int? = nil, totalCount: Int? = nil,
        source: Source = .network
    ) {
        self.items = items
        self.page = page
        self.nextPage = nextPage
        self.totalCount = totalCount
        self.source = source
    }

    public var hasMore: Bool { nextPage != nil }
}
