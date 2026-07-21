import Foundation
@_exported import Nebula

/// Persisted store for the TabNews `session_id` cookie value. Implemented in
/// `TablyInfra` on top of `NebulaKeychain` (Keychain-backed) and injected into
/// the networking layer's session interceptor.
public protocol SessionTokenStore: Sendable {
    /// The current `session_id`, or `nil` when no session is stored.
    func currentToken() async throws(NebulaError) -> String?

    /// Persist a freshly issued `session_id` (from `POST /sessions` or a
    /// rotating `Set-Cookie` on authenticated responses).
    func store(token: String) async throws(NebulaError)

    /// Clear the stored session (after `DELETE /sessions` or a 401).
    func clear() async throws(NebulaError)
}