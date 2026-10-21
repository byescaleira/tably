import Foundation

extension TabNewsRoutes {
    public static func createSession(email: String, password: String) throws
        -> Endpoint<SessionPayload>
    {
        try Endpoint(.post, ["sessions"], body: CredentialsBody(email: email, password: password))
    }

    public static func deleteSession() -> Endpoint<SessionPayload> {
        Endpoint(.delete, ["sessions"])
    }

    public static func currentUser() -> Endpoint<UserPayload> {
        Endpoint(.get, ["user"])
    }

    public static func createUser(username: String, email: String, password: String) throws
        -> Endpoint<UserPayload>
    {
        try Endpoint(
            .post, ["users"],
            body: NewUserBody(username: username, email: email, password: password))
    }

    public static func user(username: String) -> Endpoint<UserPayload> {
        Endpoint(.get, ["users", username])
    }

    public static func updateUser(username: String, _ body: UserUpdateBody) throws
        -> Endpoint<UserPayload>
    {
        guard !body.isEmpty else { throw TabNewsError.invalidRequest }
        return try Endpoint(.patch, ["users", username], body: body)
    }

    public static func activate(tokenId: String) throws -> Endpoint<TokenPayload> {
        try Endpoint(.patch, ["activation"], body: TokenBody(tokenId: tokenId))
    }

    public static func confirmEmail(tokenId: String) throws -> Endpoint<TokenPayload> {
        try Endpoint(.patch, ["email-confirmation"], body: TokenBody(tokenId: tokenId))
    }

    public static func requestRecovery(_ target: RecoveryTarget) throws -> Endpoint<TokenPayload> {
        try Endpoint(.post, ["recovery"], body: target.body)
    }

    public static func resetPassword(tokenId: String, password: String) throws
        -> Endpoint<TokenPayload>
    {
        try Endpoint(
            .patch, ["recovery"], body: PasswordResetBody(tokenId: tokenId, password: password))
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

struct PasswordResetBody: Encodable, Sendable {
    let tokenId: String
    let password: String
}
