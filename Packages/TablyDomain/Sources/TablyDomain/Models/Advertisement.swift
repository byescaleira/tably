import Foundation

/// A sponsored advertisement. The wire field is `type` (always `"markdown"`);
/// mapped to `adType` to avoid confusion with `Content.type`.
public struct Advertisement: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let slug: String
    public let title: String
    public let sourceUrl: String
    public let ownerUsername: String
    public let adType: String

    public init(id: UUID, slug: String, title: String, sourceUrl: String, ownerUsername: String, adType: String) {
        self.id = id
        self.slug = slug
        self.title = title
        self.sourceUrl = sourceUrl
        self.ownerUsername = ownerUsername
        self.adType = adType
    }

    private enum CodingKeys: String, CodingKey {
        case id, slug, title
        case sourceUrl
        case ownerUsername
        case adType = "type"
    }
}