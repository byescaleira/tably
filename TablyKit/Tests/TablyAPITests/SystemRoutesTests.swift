import Foundation
import TablyAPI
import Testing

struct SystemRoutesTests {
    private let client = TabNewsClient(transport: StubTransport())
    private let base = "https://www.tabnews.com.br/api/v1"

    private func request<Value>(_ endpoint: Endpoint<Value>) throws -> URLRequest {
        try client.request(for: endpoint, session: "token")
    }

    private func body(_ request: URLRequest) throws -> String {
        String(decoding: try #require(request.httpBody), as: UTF8.self)
    }

    @Test func asksForSponsoredContentWithItsFilters() throws {
        let query = SponsoredQuery(perPage: 1, ownerId: "owner", ignoreId: "seen", flexible: true)
        let request = try request(TabNewsRoutes.sponsored(query))
        #expect(
            request.url?.absoluteString
                == "\(base)/sponsored-beta?per_page=1&owner_id=owner&ignore_id=seen&flexible=true")
        #expect(
            try self.request(TabNewsRoutes.sponsored()).url?.absoluteString
                == "\(base)/sponsored-beta")
    }

    @Test func readsTheServerStatusVotesAndClock() throws {
        #expect(try request(TabNewsRoutes.status()).url?.absoluteString == "\(base)/status")
        #expect(
            try request(TabNewsRoutes.votesGraph()).url?.absoluteString == "\(base)/status/votes")
        #expect(try request(TabNewsRoutes.clock()).url?.absoluteString == "\(base)/swr")
    }

    @Test(arguments: [
        (AnalyticsSeries.comments, "child-content-published"),
        (.posts, "root-content-published"),
        (.signups, "users-created"),
    ])
    func readsEachAnalyticsSeries(series: AnalyticsSeries, path: String) throws {
        #expect(
            try request(TabNewsRoutes.analytics(series)).url?.absoluteString
                == "\(base)/analytics/\(path)")
    }

    @Test func listsUsersByPage() throws {
        let request = try request(TabNewsRoutes.users(PageQuery(page: 2, perPage: 100)))
        #expect(request.url?.absoluteString == "\(base)/users?page=2&per_page=100")
        #expect(request.httpMethod == "GET")
    }

    @Test func bansWithANukeBodyOnDelete() throws {
        let request = try request(try TabNewsRoutes.banUser(username: "spammer"))
        #expect(request.url?.absoluteString == "\(base)/users/spammer")
        #expect(request.httpMethod == "DELETE")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(try body(request) == #"{"ban_type":"nuke"}"#)
    }

    @Test func readsAndRunsMigrations() throws {
        let pending = try request(TabNewsRoutes.pendingMigrations())
        #expect(pending.url?.absoluteString == "\(base)/migrations")
        #expect(pending.httpMethod == "GET")
        let run = try request(TabNewsRoutes.runMigrations())
        #expect(run.httpMethod == "POST")
        #expect(run.httpBody == nil)
    }

    @Test func readsAndReviewsAFirewallEvent() throws {
        let event = try request(TabNewsRoutes.firewallEvent(id: "ev1"))
        #expect(event.url?.absoluteString == "\(base)/events/firewall/ev1")
        let review = try request(try TabNewsRoutes.reviewFirewall(id: "ev1", .undo))
        #expect(review.url?.absoluteString == "\(base)/moderations/review_firewall/ev1")
        #expect(review.httpMethod == "POST")
        #expect(try body(review) == #"{"action":"undo"}"#)
    }
}
