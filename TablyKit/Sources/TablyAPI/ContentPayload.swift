import Foundation

public enum ContentStatus: String, Encodable, FallbackDecodable, Sendable {
    case draft, published, deleted, firewall, unknown

    public static let fallback = ContentStatus.unknown
}

public enum ContentKind: String, Encodable, FallbackDecodable, Sendable {
    case content, ad, unknown

    public static let fallback = ContentKind.unknown
}

public struct ContentPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let ownerId: String?
    public let parentId: String?
    public let slug: String?
    public let title: String?
    public let body: String?
    public let status: ContentStatus?
    public let type: ContentKind?
    public let sourceUrl: String?
    public let createdAt: Date?
    public let updatedAt: Date?
    public let publishedAt: Date?
    public let deletedAt: Date?
    public let ownerUsername: String?
    public let tabcoins: Int?
    public let tabcoinsCredit: Int?
    public let tabcoinsDebit: Int?
    public let childrenDeepCount: Int?
    public let tabcash: Int?
    public let children: [ContentPayload]?
}

public struct TabcoinsPayload: Decodable, Equatable, Sendable {
    public let tabcoins: Int?
    public let tabcoinsCredit: Int?
    public let tabcoinsDebit: Int?
}
