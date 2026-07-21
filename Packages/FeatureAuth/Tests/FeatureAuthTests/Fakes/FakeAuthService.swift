import Foundation
import TablyDomain

/// In-memory `AuthService` for auth tests. Only `createSession` is exercised
/// by the auth feature; `deleteSession` is supported so the fake can be reused
/// by a future logout flow. Methods that are never exercised throw
/// `notImplemented` so accidental use fails loudly.
final class FakeAuthService: AuthService, @unchecked Sendable {
    /// The session returned by `createSession` when `createError` is nil.
    var createResult: Session = Session(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        token: "token",
        expiresAt: Date(timeIntervalSince1970: 2_000_000_000),
        createdAt: Date(timeIntervalSince1970: 1_000_000_000),
        updatedAt: Date(timeIntervalSince1970: 1_000_000_000)
    )
    /// When set, `createSession` throws this instead of returning `createResult`.
    var createError: NebulaError?
    /// Every `(email, password)` pair received by `createSession`, in order.
    private(set) var createCalls: [(email: String, password: String)] = []
    /// Number of times `deleteSession` was called.
    private(set) var deleteCalls: Int = 0

    func createSession(email: String, password: String) async throws(NebulaError) -> Session {
        createCalls.append((email, password))
        if let createError { throw createError }
        return createResult
    }

    func deleteSession() async throws(NebulaError) {
        deleteCalls += 1
    }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeAuthService", code: 0), kind: .unknown, message: "not implemented")
    }
}