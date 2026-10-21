import Foundation
import Synchronization
import TablyData
import TablyDomain

final class StubAccount: AccountRepository, Sendable {
    private struct State {
        var signIn: Result<Account, TablyError> = .failure(.invalidCredentials)
        var current: Result<Account?, TablyError> = .success(nil)
        var states: [AsyncStream<SessionState>.Continuation] = []
        var signInCalls: [(email: String, password: String)] = []
        var signOutCalls = 0
    }

    private let storage = Mutex(State())

    static func account(_ username: String = "filipe") -> Account {
        Account(person: Person(id: "u1", username: username, bio: ""))
    }

    var signInResult: Result<Account, TablyError> {
        get { storage.withLock { $0.signIn } }
        set { storage.withLock { $0.signIn = newValue } }
    }

    var currentResult: Result<Account?, TablyError> {
        get { storage.withLock { $0.current } }
        set { storage.withLock { $0.current = newValue } }
    }

    var signInCalls: [(email: String, password: String)] { storage.withLock { $0.signInCalls } }

    var signOutCalls: Int { storage.withLock { $0.signOutCalls } }

    func repositories() throws -> Repositories {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.account = self
        return repositories
    }

    func sessionStates() async -> AsyncStream<SessionState> {
        let (stream, continuation) = AsyncStream<SessionState>.makeStream()
        storage.withLock { $0.states.append(continuation) }
        return stream
    }

    func send(_ state: SessionState) {
        for continuation in storage.withLock({ $0.states }) { continuation.yield(state) }
    }

    func currentAccount() async throws -> Account? {
        try storage.withLock { $0.current }.get()
    }

    func signIn(email: String, password: String) async throws -> Account {
        try storage.withLock { state in
            state.signInCalls.append((email, password))
            return state.signIn
        }.get()
    }

    func signOut() async throws {
        storage.withLock { $0.signOutCalls += 1 }
    }

    func signUp(username: String, email: String, password: String) async throws {
        throw TablyError.onSave
    }

    func activate(token: String) async throws {
        throw TablyError.onSave
    }

    func confirmEmail(token: String) async throws {
        throw TablyError.onSave
    }

    func requestPasswordReset(email: String) async throws {
        throw TablyError.onSave
    }

    func resetPassword(token: String, password: String) async throws {
        throw TablyError.onSave
    }

    func updateProfile(_ changes: ProfileChanges) async throws -> Account {
        throw TablyError.onSave
    }
}
