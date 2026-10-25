import Foundation

public struct Publication: Identifiable, Hashable, Sendable, Codable {
    public enum Status: String, Sendable, Codable {
        case draft, published, deleted, firewall, unknown
    }

    public enum Kind: String, Sendable, Codable {
        case content, ad, unknown
    }

    public let id: String
    public var reference: PublicationReference
    public var ownerID: String?
    public var parentID: String?
    public var title: String?
    public var body: String?
    public var status: Status
    public var kind: Kind
    public var sourceURL: URL?
    public var createdAt: Date?
    public var updatedAt: Date?
    public var publishedAt: Date?
    public var tabcoins: TabcoinTotals
    public var commentCount: Int?

    public init(
        id: String, reference: PublicationReference, status: Status = .published,
        kind: Kind = .content
    ) {
        self.id = id
        self.reference = reference
        self.status = status
        self.kind = kind
        tabcoins = TabcoinTotals()
    }

    public var isComment: Bool { parentID != nil }

    public var isPublished: Bool { status == .published }

    public var acceptsActions: Bool { isPublished && kind != .unknown }
}
