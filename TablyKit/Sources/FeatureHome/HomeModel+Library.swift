import FeatureCore
import Foundation
import TablyDomain

extension HomeModel {
    public static let sectionCount = 3

    public var libraryRevision: Int { library?.revision ?? 0 }

    public var shownContinuing: [ReadingRecord] { Array(continuing.prefix(Self.sectionCount)) }

    public var shownVotes: [VoteRecord] { Array(votes.prefix(Self.sectionCount)) }

    public var shownLikes: [LikeRecord] { Array(likes.prefix(Self.sectionCount)) }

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

    func refreshSuggestions() {
        guard isProOn(), let profile, profile.isReady else {
            suggestions = []
            return
        }
        suggestions = profile.ranked(publications, excluding: knownKeys).map {
            Suggestion(publication: $0.0, reason: $0.1)
        }
    }

    private func loadProfile() async {
        guard isProOn(), let library else {
            profile = nil
            refreshSuggestions()
            return
        }
        let reads = await library.reads()
        profile = TasteProfile(
            likes: likes, reads: reads, votes: votes, now: currentDate,
            since: defaults.object(forKey: TasteProfile.resetKey) as? Date)
        knownKeys = Set(likes.map(\.reference.key) + reads.map(\.reference.key))
        refreshSuggestions()
    }

    public func showInLibrary(_ scope: LibraryScope) {
        library?.requestedScope = scope
    }
}
