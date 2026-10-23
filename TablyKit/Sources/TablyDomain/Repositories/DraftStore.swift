import Foundation
import Synchronization

public protocol DraftStore: Sendable {
    func draft(for key: String) async -> LocalDraft?
    func localDrafts() async -> [LocalDraft]
    func save(_ draft: LocalDraft, for key: String) async
    func remove(_ key: String) async
    func sentDrafts() async -> [SentDraft]
    func saveSent(_ draft: SentDraft) async
    func removeSent(_ reference: PublicationReference) async
}

public final class MemoryDraftStore: DraftStore {
    private let drafts = Mutex<[String: LocalDraft]>([:])
    private let sent = Mutex<[SentDraft]>([])

    public init() {}

    public func draft(for key: String) async -> LocalDraft? {
        drafts.withLock { $0[key] }
    }

    public func localDrafts() async -> [LocalDraft] {
        drafts.withLock { $0.values.sorted { $0.updatedAt > $1.updatedAt } }
    }

    public func save(_ draft: LocalDraft, for key: String) async {
        drafts.withLock { $0[key] = draft.isEmpty ? nil : draft }
    }

    public func remove(_ key: String) async {
        drafts.withLock { $0[key] = nil }
    }

    public func sentDrafts() async -> [SentDraft] {
        sent.withLock { $0.sorted { $0.savedAt > $1.savedAt } }
    }

    public func saveSent(_ draft: SentDraft) async {
        sent.withLock { list in
            list.removeAll { $0.reference == draft.reference }
            list.append(draft)
        }
    }

    public func removeSent(_ reference: PublicationReference) async {
        sent.withLock { $0.removeAll { $0.reference == reference } }
    }
}
