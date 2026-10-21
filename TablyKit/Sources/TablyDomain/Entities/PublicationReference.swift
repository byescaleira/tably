import Foundation

public struct PublicationReference: Hashable, Sendable, Codable {
    public let username: String
    public let slug: String

    public init(username: String, slug: String) {
        self.username = username
        self.slug = slug
    }
}
