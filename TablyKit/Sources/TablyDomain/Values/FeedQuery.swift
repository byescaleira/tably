import Foundation

public struct FeedQuery: Hashable, Sendable {
    public enum Order: String, CaseIterable, Sendable {
        case relevant, new, old
    }

    public enum Scope: String, CaseIterable, Sendable {
        case posts, comments, everything
    }

    public static let pageSizes = 1...100
    public static let defaultPageSize = 30

    public var order: Order
    public var scope: Scope
    public var page: Int
    public var pageSize: Int
    public var isCached: Bool

    public init(
        order: Order = .relevant, scope: Scope = .posts, page: Int = 1,
        pageSize: Int = FeedQuery.defaultPageSize, isCached: Bool = true
    ) {
        self.order = order
        self.scope = scope
        self.isCached = isCached
        self.page = max(page, 1)
        self.pageSize = min(max(pageSize, Self.pageSizes.lowerBound), Self.pageSizes.upperBound)
    }

    public func next(_ page: Int) -> FeedQuery {
        FeedQuery(order: order, scope: scope, page: page, pageSize: pageSize, isCached: isCached)
    }
}
