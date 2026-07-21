import Foundation
import TablyDomain

/// In-memory `UserService` for settings tests. Only `currentUser` (rewards) is
/// exercised by the settings feature; the remaining methods throw
/// `notImplemented` so accidental use fails loudly rather than silently
/// returning a default.
final class FakeUserService: UserService, @unchecked Sendable {
    /// The user returned by `currentUser` (defaults to a fixture).
    var currentUserResult: User = FakeUserService.fixtureUser
    /// When set, `currentUser` throws this instead of returning `currentUserResult`.
    var currentUserError: NebulaError?
    /// The number of times `currentUser` was called.
    private(set) var currentUserCallCount = 0

    func currentUser() async throws(NebulaError) -> User {
        currentUserCallCount += 1
        if let currentUserError { throw currentUserError }
        return currentUserResult
    }

    func createUser(email: String, password: String, username: String) async throws(NebulaError) -> User {
        throw notImplemented
    }

    func getUser(username: String) async throws(NebulaError) -> User {
        throw notImplemented
    }

    func updateUser(_ body: UpdateUserBody, username: String) async throws(NebulaError) -> User {
        throw notImplemented
    }

    func banUser(username: String, banType: BanType) async throws(NebulaError) -> User {
        throw notImplemented
    }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeUserService", code: 0), kind: .unknown, message: "not implemented")
    }

    static let fixtureUser = User(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        username: "rafael",
        email: "rafael@example.com",
        description: "fixture",
        notifications: true,
        features: [],
        tabcoins: 42,
        tabcash: 7,
        createdAt: Date(timeIntervalSince1970: 1_753_016_091),
        updatedAt: Date(timeIntervalSince1970: 1_753_016_500)
    )
}