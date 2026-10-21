import Foundation

public struct ProfileChanges: Hashable, Sendable {
    public var username: String?
    public var email: String?
    public var bio: String?
    public var notifications: Bool?

    public init(
        username: String? = nil, email: String? = nil, bio: String? = nil,
        notifications: Bool? = nil
    ) {
        self.username = username
        self.email = email
        self.bio = bio
        self.notifications = notifications
    }

    public var isEmpty: Bool {
        username == nil && email == nil && bio == nil && notifications == nil
    }
}
