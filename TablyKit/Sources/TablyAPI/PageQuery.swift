import Foundation

public struct PageQuery: Equatable, Sendable {
    public var page: Int?
    public var perPage: Int?

    public init(page: Int? = nil, perPage: Int? = nil) {
        self.page = page
        self.perPage = perPage
    }

    var items: [URLQueryItem] {
        [
            page.map { URLQueryItem(name: "page", value: String($0)) },
            perPage.map { URLQueryItem(name: "per_page", value: String($0)) },
        ].compactMap(\.self)
    }
}
