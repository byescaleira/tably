import Foundation
import TablyDomain

/// In-memory `UserService` for profile tests. `currentUser`, `getUser`, and
/// `updateUser` are exercised by the profile; the remaining methods throw
/// `notImplemented` so accidental use fails loudly rather than silently
/// returning a default.
///
/// `@unchecked Sendable` because the configurable result/error properties are
/// mutable reference-type state shared with the test suite — the
/// `.serialized` trait on the test suite serializes access.
final class FakeUserService: UserService, @unchecked Sendable {
    /// Result returned by `currentUser` (defaults to a stub self user).
    var currentUserResult: User = FakeUserService.selfUser
    /// When set, `currentUser` throws this instead of returning its result.
    var currentUserError: NebulaError?

    /// Result returned by `getUser(username:)` (defaults to a stub public user).
    var getUserResult: User = FakeUserService.publicUser
    /// When set, `getUser` throws this instead of returning its result.
    var getUserError: NebulaError?
    /// Every username received by `getUser`, in order.
    private(set) var getUserUsernames: [String] = []

    /// Result returned by `updateUser(_:username:)`.
    var updateUserResult: User = FakeUserService.updatedUser
    /// When set, `updateUser` throws this instead of returning its result.
    var updateUserError: NebulaError?
    /// Every `(body, username)` pair received by `updateUser`, in order.
    private(set) var updateUserCalls: [(body: UpdateUserBody, username: String)] = []

    func currentUser() async throws(NebulaError) -> User {
        if let currentUserError { throw currentUserError }
        return currentUserResult
    }

    func getUser(username: String) async throws(NebulaError) -> User {
        getUserUsernames.append(username)
        if let getUserError { throw getUserError }
        return getUserResult
    }

    func updateUser(_ body: UpdateUserBody, username: String) async throws(NebulaError) -> User {
        updateUserCalls.append((body, username))
        if let updateUserError { throw updateUserError }
        return updateUserResult
    }

    func createUser(email: String, password: String, username: String) async throws(NebulaError) -> User {
        throw notImplemented
    }

    func banUser(username: String, banType: BanType) async throws(NebulaError) -> User {
        throw notImplemented
    }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeUserService", code: 0), kind: .unknown, message: "not implemented")
    }

    // MARK: - Fixtures

    static let selfUser = User(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        username: "rafa",
        email: "rafa@example.com",
        description: "self desc",
        notifications: true,
        features: [],
        tabcoins: 10,
        tabcash: 2,
        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
        updatedAt: Date(timeIntervalSince1970: 1_700_000_500)
    )

    static let publicUser = User(
        id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        username: "other",
        description: "public desc",
        features: [],
        tabcoins: 5,
        tabcash: 1,
        createdAt: Date(timeIntervalSince1970: 1_700_001_000),
        updatedAt: Date(timeIntervalSince1970: 1_700_001_500)
    )

    static let updatedUser = User(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        username: "rafa",
        email: "rafa@example.com",
        description: "edited desc",
        notifications: false,
        features: [],
        tabcoins: 10,
        tabcash: 2,
        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
        updatedAt: Date(timeIntervalSince1970: 1_700_002_000)
    )
}