import Foundation

public enum UserFeature: String, Encodable, FallbackDecodable, Sendable {
    case createUser = "create:user"
    case readUser = "read:user"
    case readUserSelf = "read:user:self"
    case updateUser = "update:user"
    case readMigration = "read:migration"
    case createMigration = "create:migration"
    case readActivationToken = "read:activation_token"
    case readRecoveryToken = "read:recovery_token"
    case readEmailConfirmationToken = "read:email_confirmation_token"
    case createSession = "create:session"
    case readSession = "read:session"
    case readContent = "read:content"
    case updateContent = "update:content"
    case createContent = "create:content"
    case createRootContent = "create:content:text_root"
    case createChildContent = "create:content:text_child"
    case readContentList = "read:content:list"
    case readContentTabcoins = "read:content:tabcoins"
    case readUserList = "read:user:list"
    case readOthersVotes = "read:votes:others"
    case updateOthersContent = "update:content:others"
    case updateOtherUsers = "update:user:others"
    case banUser = "ban:user"
    case createRecoveryTokenByUsername = "create:recovery_token:username"
    case readFirewall = "read:firewall"
    case reviewFirewall = "review:firewall"
    case nuked
    case readAdList = "read:ad:list"
    case unknown

    public static let fallback = UserFeature.unknown
}

public struct UserPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let username: String?
    public let email: String?
    public let description: String?
    public let notifications: Bool?
    public let features: [UserFeature]?
    public let tabcoins: Int?
    public let tabcash: Int?
    public let createdAt: Date?
    public let updatedAt: Date?
}

public struct SessionPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let token: String?
    public let expiresAt: Date?
    public let createdAt: Date?
    public let updatedAt: Date?
}

public struct TokenPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let used: Bool?
    public let expiresAt: Date?
    public let createdAt: Date?
    public let updatedAt: Date?
}
