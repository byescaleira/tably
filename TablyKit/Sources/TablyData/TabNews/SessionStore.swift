import Foundation
import TablyAPI
import TablyDomain

actor SessionStore: SessionAccess {
    private let credentials: any CredentialStore
    private let now: @Sendable () -> Date
    private var listeners: [UUID: AsyncStream<SessionState>.Continuation] = [:]
    private(set) var announced: SessionState

    init(credentials: any CredentialStore, now: @escaping @Sendable () -> Date = { .now }) {
        self.credentials = credentials
        self.now = now
        announced = credentials.read() == nil ? .signedOut : .signedIn
    }

    var state: SessionState { currentToken == nil ? .signedOut : .signedIn }

    func token() async -> String? { currentToken }

    func storedSession() -> StoredSession? {
        currentToken == nil ? nil : credentials.read()
    }

    func apply(_ cookie: SessionCookie) async {
        switch cookie {
        case .set(let token, let expiresAt):
            store(token: token, expiresAt: expiresAt)
        case .cleared:
            clear()
        }
    }

    func expire(token: String?) async {
        guard credentials.read()?.token == token else { return }
        clear()
    }

    func store(token: String, expiresAt: Date?) {
        stage(token: token, expiresAt: expiresAt)
        announceChange()
    }

    func stage(token: String, expiresAt: Date?) {
        credentials.write(StoredSession(token: token, expiresAt: expiresAt))
    }

    func publish() {
        announceChange()
    }

    func clear() {
        credentials.delete()
        announceChange()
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
        guard let stored = credentials.read() else {
            announceChange(to: .signedOut)
            return nil
        }
        if let expiresAt = stored.expiresAt, expiresAt <= now() {
            credentials.delete()
            announceChange(to: .signedOut)
            return nil
        }
        return stored.token
    }

    private func announceChange() {
        announceChange(to: state)
    }

    private func announceChange(to state: SessionState) {
        guard state != announced else { return }
        announced = state
        for listener in listeners.values { listener.yield(state) }
    }

    private func removeListener(_ id: UUID) {
        listeners[id] = nil
    }
}
