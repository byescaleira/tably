import Foundation

public struct Person: Identifiable, Hashable, Sendable {
    public let id: String
    public var username: String
    public var bio: String
    public var tabcoins: Int?
    public var tabcash: Int?
    public var createdAt: Date?

    public init(id: String, username: String, bio: String = "") {
        self.id = id
        self.username = username
        self.bio = bio
    }
}
