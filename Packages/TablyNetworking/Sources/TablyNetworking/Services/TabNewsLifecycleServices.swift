import Foundation
import Nebula
import TablyDomain

/// `ActivationService` backed by `PATCH /activation` (body `{ token_id }`).
public struct TabNewsActivationService: ActivationService {
    public let client: any NebulaHTTPClient
    public init(client: any NebulaHTTPClient) { self.client = client }

    public func activate(tokenId: UUID) async throws(NebulaError) -> Token {
        try await request(client, .activate(tokenId: tokenId), as: Token.self)
    }
}

/// `EmailConfirmationService` backed by `PATCH /email-confirmation` (body `{ token_id }`).
public struct TabNewsEmailConfirmationService: EmailConfirmationService {
    public let client: any NebulaHTTPClient
    public init(client: any NebulaHTTPClient) { self.client = client }

    public func confirmEmail(tokenId: UUID) async throws(NebulaError) -> Token {
        try await request(client, .confirmEmail(tokenId: tokenId), as: Token.self)
    }
}

/// `RecoveryService` backed by `POST /recovery` (request) and `PATCH /recovery`
/// (reset, body `{ token_id, password }`).
public struct TabNewsRecoveryService: RecoveryService {
    public let client: any NebulaHTTPClient
    public init(client: any NebulaHTTPClient) { self.client = client }

    public func requestRecovery(email: String) async throws(NebulaError) {
        try await requestVoid(client, .requestRecovery(email: email))
    }

    public func resetPassword(tokenId: UUID, password: String) async throws(NebulaError) -> Token {
        try await request(client, .resetPassword(tokenId: tokenId, password: password), as: Token.self)
    }
}