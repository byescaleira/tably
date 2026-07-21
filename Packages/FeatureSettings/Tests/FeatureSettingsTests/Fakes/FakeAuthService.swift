import Foundation
import TablyDomain

/// In-memory `AuthService` for settings tests. Only `deleteSession` (sign out)
/// is exercised by the settings feature; `createSession` throws `notImplemented`
/// so accidental use fails loudly rather than silently returning a default.
final class FakeAuthService: AuthService, @unchecked Sendable {
    /// When set, `deleteSession` throws this instead of succeeding.
    var deleteSessionError: NebulaError?
    /// The number of times `deleteSession` was called.
    private(set) var deleteSessionCallCount = 0

    func deleteSession() async throws(NebulaError) {
        deleteSessionCallCount += 1
        if let deleteSessionError { throw deleteSessionError }
    }

    func createSession(email: String, password: String) async throws(NebulaError) -> Session {
        throw notImplemented
    }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeAuthService", code: 0), kind: .unknown, message: "not implemented")
    }
}