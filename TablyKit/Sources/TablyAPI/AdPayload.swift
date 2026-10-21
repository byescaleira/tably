import Foundation

public struct AdPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let slug: String?
    public let title: String?
    public let sourceUrl: String?
    public let ownerUsername: String?
    public let type: String?
}
