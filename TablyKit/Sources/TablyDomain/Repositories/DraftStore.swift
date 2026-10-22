import Foundation
import Synchronization

public protocol DraftStore: Sendable {
    func draft(for key: String) async -> LocalDraft?
    func save(_ draft: LocalDraft, for key: String) async
    func remove(_ key: String) async
}

public final class MemoryDraftStore: DraftStore {
    private let drafts = Mutex<[String: LocalDraft]>([:])

    public init() {}

    public func draft(for key: String) async -> LocalDraft? {
        drafts.withLock { $0[key] }
    }

    public func save(_ draft: LocalDraft, for key: String) async {
        drafts.withLock { $0[key] = draft.isEmpty ? nil : draft }
    }

    public func remove(_ key: String) async {
        drafts.withLock { $0[key] = nil }
    }
}
