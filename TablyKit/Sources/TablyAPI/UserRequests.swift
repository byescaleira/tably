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

public enum RecoveryTarget: Equatable, Sendable {
    case email(String)
    case username(String)

    var body: RecoveryBody {
        switch self {
        case .email(let email): RecoveryBody(email: email, username: nil)
        case .username(let username): RecoveryBody(email: nil, username: username)
        }
    }
}

struct CredentialsBody: Encodable, Sendable {
    let email: String
    let password: String
}

struct NewUserBody: Encodable, Sendable {
    let username: String
    let email: String
    let password: String
}

struct TokenBody: Encodable, Sendable {
    let tokenId: String
}

struct RecoveryBody: Encodable, Sendable {
    let email: String?
    let username: String?
}

struct PasswordResetBody: Encodable, Sendable {
    let tokenId: String
    let password: String
}
