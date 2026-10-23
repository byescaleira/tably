import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class PublishModel {
    public private(set) var drafts: [LocalDraft] = []
    public private(set) var isLoaded = false
    public internal(set) var pendingDiscard: LocalDraft?
    public let tabNews: DraftsModel
    @ObservationIgnored let repositories: Repositories
    @ObservationIgnored let session: SessionModel?
    @ObservationIgnored let now: @Sendable () -> Date
    @ObservationIgnored private var request = 0

    public init(
        repositories: Repositories, session: SessionModel? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.repositories = repositories
        self.session = session
        self.now = now
        tabNews = DraftsModel(
            repositories: repositories, owner: session?.account?.person.username ?? "", now: now)
    }

    public var isSignedIn: Bool { session?.isSignedIn ?? false }

    public var ownerPrefix: String? {
        if let id = session?.account?.person.id { return "\(id)/" }
        return isSignedIn ? nil : "/"
    }

    public func load() async {
        request += 1
        let current = request
        let prefix = ownerPrefix
        let loaded = await repositories.drafts.localDrafts().filter { draft in
            guard let prefix, let key = draft.key, draft.target != nil else { return false }
            return key.hasPrefix(prefix)
        }
        guard current == request, !Task.isCancelled else { return }
        drafts = loaded
        isLoaded = true
        if isSignedIn { await tabNews.load() }
    }

    public func target(of draft: LocalDraft) -> ComposeTarget {
        draft.target ?? .newPost
    }

    public var isConfirmingDiscard: Bool {
        get { pendingDiscard != nil }
        set { if !newValue { pendingDiscard = nil } }
    }

    public func confirmDiscard(of draft: LocalDraft) {
        pendingDiscard = draft
    }

    public func discardPending() async {
        guard let key = pendingDiscard?.key else { return }
        pendingDiscard = nil
        await repositories.drafts.remove(key)
        await load()
    }
}
