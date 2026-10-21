import Foundation
import TablyAPI
import TablyDomain

actor SessionStore: SessionAccess {
    private let credentials: any CredentialStore
    private let now: @Sendable () -> Date
    private var listeners: [UUID: AsyncStream<SessionState>.Continuation] = [:]

    init(credentials: any CredentialStore, now: @escaping @Sendable () -> Date = { .now }) {
        self.credentials = credentials
        self.now = now
    }

    var state: SessionState { currentToken == nil ? .signedOut : .signedIn }

    func token() async -> String? { currentToken }

    func apply(_ cookie: SessionCookie) async {
        switch cookie {
        case .set(let token, let expiresAt):
            store(token: token, expiresAt: expiresAt)
        case .cleared:
            clear()
        }
    }

    func expire() async {
        clear()
    }

    func store(token: String, expiresAt: Date?) {
        let before = state
        credentials.write(StoredSession(token: token, expiresAt: expiresAt))
        announce(from: before)
    }

    func clear() {
        let before = state
        credentials.delete()
        announce(from: before)
    }

    func states() -> AsyncStream<SessionState> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<SessionState>.makeStream()
        listeners[id] = continuation
        continuation.yield(state)
        continuation.onTermination = { _ in Task { await self.removeListener(id) } }
        return stream
    }

    private var currentToken: String? {
        guard let stored = credentials.read() else { return nil }
        if let expiresAt = stored.expiresAt, expiresAt <= now() {
            credentials.delete()
            return nil
        }
        return stored.token
    }

    private func announce(from before: SessionState) {
        let after = state
        guard after != before else { return }
        for listener in listeners.values { listener.yield(after) }
    }

    private func removeListener(_ id: UUID) {
        listeners[id] = nil
    }
}
