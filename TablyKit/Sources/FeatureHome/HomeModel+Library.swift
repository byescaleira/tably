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
    }

    public func showInLibrary(_ scope: LibraryScope) {
        library?.requestedScope = scope
    }
}
