import Foundation
import TablyDomain

/// In-memory `UserService` for auth tests. Only `createUser` is exercised by
/// the auth feature; the remaining methods throw `notImplemented` so
/// accidental use fails loudly rather than silently returning a default.
final class FakeUserService: UserService, @unchecked Sendable {
    /// The user returned by `createUser` when `createError` is nil.
    var createResult: User = User(
        id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        username: "newuser",
        email: "new@example.com",
        description: "",
        features: [],
        tabcoins: 0,
        tabcash: 0,
        createdAt: Date(timeIntervalSince1970: 1_000_000_000),
        updatedAt: Date(timeIntervalSince1970: 1_000_000_000)
    )
    /// When set, `createUser` throws this instead of returning `createResult`.
    var createError: NebulaError?
    /// Every `(email, password, username)` triple received by `createUser`, in
    /// order.
    private(set) var createCalls: [(email: String, password: String, username: String)] = []

    func createUser(email: String, password: String, username: String) async throws(NebulaError) -> User {
        createCalls.append((email, password, username))
        if let createError { throw createError }
        return createResult
    }

    func currentUser() async throws(NebulaError) -> User { throw notImplemented }
    func getUser(username: String) async throws(NebulaError) -> User { throw notImplemented }
    func updateUser(_ body: UpdateUserBody, username: String) async throws(NebulaError) -> User { throw notImplemented }
    func banUser(username: String, banType: BanType) async throws(NebulaError) -> User { throw notImplemented }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeUserService", code: 0), kind: .unknown, message: "not implemented")
    }
}