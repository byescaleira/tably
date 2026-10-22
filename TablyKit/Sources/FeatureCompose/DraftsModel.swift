import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class DraftsModel {
    public private(set) var drafts: [SentDraft] = []
    public private(set) var isLoaded = false
    public private(set) var isDeleting = false
    public private(set) var problem: TablyError?
    public var pendingDeletion: SentDraft?
    @ObservationIgnored let repositories: Repositories
    @ObservationIgnored let now: @Sendable () -> Date
    @ObservationIgnored private var request = 0

    public init(repositories: Repositories, now: @escaping @Sendable () -> Date = { .now }) {
        self.repositories = repositories
        self.now = now
    }

    public var isEmpty: Bool { isLoaded && drafts.isEmpty }

    public func load() async {
        request += 1
        let current = request
        let loaded = await repositories.drafts.sentDrafts()
        guard current == request, !Task.isCancelled else { return }
        drafts = loaded
        isLoaded = true
    }

    public func target(of draft: SentDraft) -> ComposeTarget {
        .edit(draft.reference)
    }

    public var isConfirmingDeletion: Bool {
        get { pendingDeletion != nil }
        set { if !newValue, !isDeleting { pendingDeletion = nil } }
    }

    public func confirmDeletion(of draft: SentDraft) {
        problem = nil
        pendingDeletion = draft
    }

    public func cancelDeletion() {
        guard !isDeleting else { return }
        pendingDeletion = nil
    }

    public func deletePending() async {
        guard let draft = pendingDeletion, !isDeleting else { return }
        isDeleting = true
        problem = nil
        do {
            try await repositories.publications.delete(draft.reference)
            await repositories.drafts.removeSent(draft.reference)
        } catch TablyError.missingRecord {
            await repositories.drafts.removeSent(draft.reference)
        } catch is CancellationError {
        } catch {
            problem = error as? TablyError ?? .onRemove
        }
        isDeleting = false
        pendingDeletion = nil
        await load()
    }
}
