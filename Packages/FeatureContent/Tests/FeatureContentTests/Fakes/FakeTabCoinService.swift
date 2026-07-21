import Foundation
import TablyDomain

/// In-memory `TabCoinService` for content detail tests. `vote` is the only
/// method; it returns a configurable result or throws a configurable error.
final class FakeTabCoinService: TabCoinService, @unchecked Sendable {
    /// Result returned by `vote(username:slug:transaction:)`.
    var voteResult: TabCoinVoteResult = TabCoinVoteResult(tabcoins: 0, tabcoinsCredit: 0, tabcoinsDebit: 0)
    /// When set, `vote` throws this instead of returning `voteResult`.
    var voteError: NebulaError?
    private(set) var voteCalls: [(username: String, slug: String, transaction: TransactionType)] = []

    func vote(username: String, slug: String, transaction: TransactionType) async throws(NebulaError) -> TabCoinVoteResult {
        voteCalls.append((username, slug, transaction))
        if let voteError { throw voteError }
        return voteResult
    }
}