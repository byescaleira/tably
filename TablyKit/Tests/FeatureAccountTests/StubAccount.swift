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
        var signUp: Result<Void, TablyError> = .success(())
        var signUpCalls: [String] = []
        var activate: Result<Void, TablyError> = .success(())
        var activated: [String] = []
        var request: Result<Void, TablyError> = .success(())
        var requested: [String] = []
        var reset: Result<Void, TablyError> = .success(())
        var resets: [(token: String, password: String)] = []
        var update: Result<Account, TablyError>?
        var updates: [ProfileChanges] = []
        var confirm: Result<Void, TablyError> = .success(())
        var confirmed: [String] = []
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

    var signUpResult: Result<Void, TablyError> {
        get { storage.withLock { $0.signUp } }
        set { storage.withLock { $0.signUp = newValue } }
    }

    var activateResult: Result<Void, TablyError> {
        get { storage.withLock { $0.activate } }
        set { storage.withLock { $0.activate = newValue } }
    }

    var signUpCalls: [String] { storage.withLock { $0.signUpCalls } }

    var requestResult: Result<Void, TablyError> {
        get { storage.withLock { $0.request } }
        set { storage.withLock { $0.request = newValue } }
    }

    var resetResult: Result<Void, TablyError> {
        get { storage.withLock { $0.reset } }
        set { storage.withLock { $0.reset = newValue } }
    }

    var requested: [String] { storage.withLock { $0.requested } }

    var updateResult: Result<Account, TablyError>? {
        get { storage.withLock { $0.update } }
        set { storage.withLock { $0.update = newValue } }
    }

    var confirmResult: Result<Void, TablyError> {
        get { storage.withLock { $0.confirm } }
        set { storage.withLock { $0.confirm = newValue } }
    }

    var updates: [ProfileChanges] { storage.withLock { $0.updates } }

    var confirmed: [String] { storage.withLock { $0.confirmed } }

    var resets: [(token: String, password: String)] { storage.withLock { $0.resets } }

    var activated: [String] { storage.withLock { $0.activated } }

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
        try storage.withLock { state in
            state.signUpCalls.append(username)
            return state.signUp
        }.get()
    }

    func activate(token: String) async throws {
        try storage.withLock { state in
            state.activated.append(token)
            return state.activate
        }.get()
    }

    func confirmEmail(token: String) async throws {
        try storage.withLock { state in
            state.confirmed.append(token)
            return state.confirm
        }.get()
    }

    func requestPasswordReset(email: String) async throws {
        try storage.withLock { state in
            state.requested.append(email)
            return state.request
        }.get()
    }

    func resetPassword(token: String, password: String) async throws {
        try storage.withLock { state in
            state.resets.append((token, password))
            return state.reset
        }.get()
    }

    func updateProfile(_ changes: ProfileChanges) async throws -> Account {
        try storage.withLock { state in
            state.updates.append(changes)
            if let update = state.update { return update }
            var account = try state.current.get() ?? StubAccount.account()
            if let username = changes.username { account.person.username = username }
            if let bio = changes.bio { account.person.bio = bio }
            if let notifications = changes.notifications { account.notifications = notifications }
            state.current = .success(account)
            return .success(account)
        }.get()
    }
}
