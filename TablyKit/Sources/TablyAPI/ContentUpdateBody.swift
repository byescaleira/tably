import Foundation

public struct ContentUpdateBody: Encodable, Equatable, Sendable {
    public var slug: String?
    public var title: String?
    public var body: String?
    public var status: ContentStatus?
    public var sourceUrl: String?
    public var removesSourceUrl: Bool

    public init(
        slug: String? = nil, title: String? = nil, body: String? = nil,
        status: ContentStatus? = nil, sourceUrl: String? = nil, removesSourceUrl: Bool = false
    ) {
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.sourceUrl = sourceUrl
        self.removesSourceUrl = removesSourceUrl
    }

    public var isEmpty: Bool {
        slug == nil && title == nil && body == nil && status == nil && sourceUrl == nil
            && !removesSourceUrl
    }

    private enum CodingKeys: String, CodingKey {
        case slug, title, body, status, sourceUrl
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(slug, forKey: .slug)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(body, forKey: .body)
        try container.encodeIfPresent(status, forKey: .status)
        if removesSourceUrl {
            try container.encodeNil(forKey: .sourceUrl)
        } else {
            try container.encodeIfPresent(sourceUrl, forKey: .sourceUrl)
        }
    }
}
