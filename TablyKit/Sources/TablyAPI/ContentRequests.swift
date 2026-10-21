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

public struct NewContentBody: Encodable, Equatable, Sendable {
    public var parentId: String?
    public var slug: String?
    public var title: String?
    public var body: String
    public var status: ContentStatus?
    public var type: ContentKind?
    public var sourceUrl: String?

    public init(
        parentId: String? = nil, title: String? = nil, body: String,
        status: ContentStatus? = nil, sourceUrl: String? = nil
    ) {
        self.parentId = parentId
        self.title = title
        self.body = body
        self.status = status
        self.sourceUrl = sourceUrl
    }
}

public struct ContentUpdateBody: Encodable, Equatable, Sendable {
    public var slug: String?
    public var title: String?
    public var body: String?
    public var status: ContentStatus?
    public var sourceUrl: String?

    public init(
        slug: String? = nil, title: String? = nil, body: String? = nil,
        status: ContentStatus? = nil, sourceUrl: String? = nil
    ) {
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.sourceUrl = sourceUrl
    }

    public var isEmpty: Bool {
        slug == nil && title == nil && body == nil && status == nil && sourceUrl == nil
    }
}

public enum TabcoinsTransaction: String, Encodable, Sendable {
    case credit, debit
}

struct TabcoinsBody: Encodable, Sendable {
    let transactionType: TabcoinsTransaction
}
