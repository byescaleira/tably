import Foundation
import Nebula
import TablyDomain

/// `AuthService` backed by `POST /sessions` + `DELETE /sessions`.
/// Persists the `session_id` (from the response body `token`) into the
/// `SessionTokenStore` on create, and clears it on delete.
public struct TabNewsAuthService: AuthService {
    public let client: any NebulaHTTPClient
    public let sessionStore: any SessionTokenStore

    public init(client: any NebulaHTTPClient, sessionStore: any SessionTokenStore) {
        self.client = client
        self.sessionStore = sessionStore
    }

    public func createSession(email: String, password: String) async throws(NebulaError) -> Session {
        let session = try await request(client, .createSession(email: email, password: password), as: Session.self)
        try await sessionStore.store(token: session.token)
        return session
    }

    public func deleteSession() async throws(NebulaError) {
        let response = try await sendChecked(client, .deleteSession)
        try ensureSuccess(response)
        try await sessionStore.clear()
    }
}