import Foundation

public enum ContentStrategy: String, Sendable {
    case relevant, new, old
}

public struct ContentListQuery: Equatable, Sendable {
    public var strategy: ContentStrategy?
    public var withRoot: Bool?
    public var withChildren: Bool?
    public var page: Int?
    public var perPage: Int?

    public init(
        strategy: ContentStrategy? = nil, withRoot: Bool? = nil, withChildren: Bool? = nil,
        page: Int? = nil, perPage: Int? = nil
    ) {
        self.strategy = strategy
        self.withRoot = withRoot
        self.withChildren = withChildren
        self.page = page
        self.perPage = perPage
    }

    var items: [URLQueryItem] {
        [
            strategy.map { URLQueryItem(name: "strategy", value: $0.rawValue) },
            withRoot.map { URLQueryItem(name: "with_root", value: String($0)) },
            withChildren.map { URLQueryItem(name: "with_children", value: String($0)) },
            page.map { URLQueryItem(name: "page", value: String($0)) },
            perPage.map { URLQueryItem(name: "per_page", value: String($0)) },
        ].compactMap(\.self)
    }
}
