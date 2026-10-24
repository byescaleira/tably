import FeatureCore
import Foundation
import TablyDomain

extension ContentModel {
    public var canLike: Bool {
        library != nil && phase == .loaded && !isComment && !isUnavailable
    }

    public var isLiked: Bool {
        guard let publication else { return false }
        return library?.isLiked(publication.reference) ?? false
    }

    public var likeTitle: String {
        isLiked ? String(appLocalized: "Unlike") : String(appLocalized: "Like")
    }

    public func saveTitle(isSaved: Bool) -> String {
        isSaved ? String(appLocalized: "Remove from Saved") : String(appLocalized: "Save")
    }

    public var savedValue: String { String(appLocalized: "Saved for offline reading") }

    public func toggleLike() async {
        guard canLike, let publication else { return }
        await library?.toggleLike(publication)
    }

    public func readingProgressChanged(_ progress: Double, force: Bool = false) async {
        guard phase == .loaded, !isUnavailable, let publication else { return }
        await library?.recordProgress(progress, of: publication, force: force)
    }

    public var isReadyForReading: Bool { phase == .loaded && !isUnavailable && hasBody }

    public func takeRestoredProgress() -> Double? {
        defer { restoredProgress = nil }
        return restoredProgress
    }

    func recordOpen() async {
        guard !isOpenRecorded, phase == .loaded, !isUnavailable, let publication else { return }
        isOpenRecorded = true
        Task { await TablyTips.record(TablyTips.postOpened) }
        restoredProgress = await library?.recordOpen(publication)
    }

    func recordVote(_ direction: VoteDirection, on content: Publication) async {
        guard let owner = session?.account?.person.id else { return }
        await library?.recordVote(direction, on: content, owner: owner)
        await session?.loadAccount()
    }
}
