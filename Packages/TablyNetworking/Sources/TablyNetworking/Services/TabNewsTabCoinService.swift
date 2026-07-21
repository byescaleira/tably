import Foundation
import Nebula
import TablyDomain

/// `TabCoinService` backed by `POST /contents/[username]/[slug]/tabcoins`.
public struct TabNewsTabCoinService: TabCoinService {
    public let client: any NebulaHTTPClient

    public init(client: any NebulaHTTPClient) {
        self.client = client
    }

    public func vote(username: String, slug: String, transaction: TransactionType) async throws(NebulaError) -> TabCoinVoteResult {
        try await request(client, .vote(username: username, slug: slug, transaction: transaction), as: TabCoinVoteResult.self)
    }
}