import Foundation

public struct UserUpdateBody: Encodable, Equatable, Sendable {
    public var username: String?
    public var email: String?
    public var description: String?
    public var notifications: Bool?

    public init(
        username: String? = nil, email: String? = nil, description: String? = nil,
        notifications: Bool? = nil
    ) {
        self.username = username
        self.email = email
        self.description = description
        self.notifications = notifications
    }

    public var isEmpty: Bool {
        username == nil && email == nil && description == nil && notifications == nil
    }
}
