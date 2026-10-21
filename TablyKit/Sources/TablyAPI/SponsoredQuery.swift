import Foundation

public struct SponsoredQuery: Equatable, Sendable {
    public var perPage: Int?
    public var ownerId: String?
    public var ignoreId: String?
    public var flexible: Bool?

    public init(
        perPage: Int? = nil, ownerId: String? = nil, ignoreId: String? = nil, flexible: Bool? = nil
    ) {
        self.perPage = perPage
        self.ownerId = ownerId
        self.ignoreId = ignoreId
        self.flexible = flexible
    }

    var items: [URLQueryItem] {
        [
            perPage.map { URLQueryItem(name: "per_page", value: String($0)) },
            ownerId.map { URLQueryItem(name: "owner_id", value: $0) },
            ignoreId.map { URLQueryItem(name: "ignore_id", value: $0) },
            flexible.map { URLQueryItem(name: "flexible", value: String($0)) },
        ].compactMap(\.self)
    }
}
