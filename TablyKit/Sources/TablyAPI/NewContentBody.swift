import Foundation

public struct NewContentBody: Encodable, Equatable, Sendable {
    public var parentId: String?
    public var slug: String?
    public var title: String?
    public var body: String
    public var status: ContentStatus?
    public var type: ContentKind?
    public var sourceUrl: String?

    public init(
        parentId: String? = nil, slug: String? = nil, title: String? = nil, body: String,
        status: ContentStatus? = nil, type: ContentKind? = nil, sourceUrl: String? = nil
    ) {
        self.parentId = parentId
        self.slug = slug
        self.title = title
        self.body = body
        self.status = status
        self.type = type
        self.sourceUrl = sourceUrl
    }
}
