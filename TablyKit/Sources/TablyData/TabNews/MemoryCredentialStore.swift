import Foundation
import Synchronization

final class MemoryCredentialStore: CredentialStore {
    private let stored: Mutex<StoredSession?>

    init(_ session: StoredSession? = nil) {
        stored = Mutex(session)
    }

    func read() -> StoredSession? {
        stored.withLock { $0 }
    }

    func write(_ session: StoredSession) {
        stored.withLock { $0 = session }
    }

    func delete() {
        stored.withLock { $0 = nil }
    }
}
