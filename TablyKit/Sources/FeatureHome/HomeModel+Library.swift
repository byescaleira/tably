import FeatureCore
import Foundation
import TablyDomain

extension HomeModel {
    public static let sectionCount = 3

    public var libraryRevision: Int { library?.revision ?? 0 }

    public var shownContinuing: [ReadingRecord] {
        Array(continuing.filter { isVisible($0.reference) }.prefix(Self.sectionCount))
    }

    public var shownVotes: [VoteRecord] {
        Array(votes.filter { isVisible($0.publication.reference) }.prefix(Self.sectionCount))
    }

    public var shownLikes: [LikeRecord] {
        Array(likes.filter { isVisible($0.reference) }.prefix(Self.sectionCount))
    }

    public var shownSuggestions: [Suggestion] {
        suggestions.filter {
            isVisible($0.publication.reference)
                && library?.isMuted($0.publication.title ?? "", in: .home) != true
        }
    }

    func isVisible(_ reference: PublicationReference) -> Bool {
        library?.isVisible(reference) ?? true
    }

    public var weekChange: Int? { isSignedIn ? trend.weekChange(now: currentDate) : nil }

    public var bars: [BalanceTrend.Bar] { isSignedIn ? trend.bars(now: currentDate) : [] }

    public func loadLibrary() async {
        guard let library else { return }
        continuing = await library.continuing()
        likes = await library.likes()
        if let owner = person?.id {
            votes = await library.votes(owner: owner)
            trend = BalanceTrend(records: await library.balances(owner: owner))
        } else {
            votes = []
            trend = BalanceTrend(records: [])
        }
        await loadProfile()
    }

    public struct Suggestion: Identifiable, Hashable {
        public let publication: Publication
        public let reason: TasteProfile.Reason

        public var id: String { publication.id }
    }

    func refreshSuggestions() async {
        guard isProOn(), let profile, profile.isReady else {
            suggestions = []
            return
        }
        let candidates = publications.filter { isVisible($0.reference) }
        let excluded = knownKeys.union(highlights.map(\.reference.key))
        let ranked = await Task.detached(priority: .utility) {
            profile.ranked(candidates, excluding: excluded)
        }.value
        suggestions = ranked.map { Suggestion(publication: $0.0, reason: $0.1) }
    }

    private func loadProfile() async {
        guard isProOn(), let library else {
            profile = nil
            await refreshSuggestions()
            return
        }
        let reads = await library.reads()
        let likes = likes
        let votes = votes
        let now = currentDate
        let since = defaults.object(forKey: TasteProfile.resetKey) as? Date
        profile = await Task.detached(priority: .utility) {
            TasteProfile(likes: likes, reads: reads, votes: votes, now: now, since: since)
        }.value
        knownKeys = Set(likes.map(\.reference.key) + reads.map(\.reference.key))
        await refreshSuggestions()
    }

    public func showInLibrary(_ scope: LibraryScope) {
        library?.requestedScope = scope
    }
}
