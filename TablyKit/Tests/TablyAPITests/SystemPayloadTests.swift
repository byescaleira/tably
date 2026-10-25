import Foundation
import TablyAPI
import Testing

struct SystemPayloadTests {
    private func value<Value>(_ endpoint: Endpoint<Value>, fixture: String) async throws -> Value {
        let transport = try StubTransport(fixture: fixture)
        return try await TabNewsClient(transport: transport).send(endpoint).value
    }

    @Test func decodesSponsoredContentAsMarkdownAds() async throws {
        let ads = try await value(TabNewsRoutes.sponsored(), fixture: "sponsored")
        #expect(ads.first?.title == "Curso de Swift do zero")
        #expect(ads.first?.ownerUsername == "escolaswift")
        #expect(ads.first?.type == "markdown")
    }

    @Test func decodesTheStatusWithItsOffsetDate() async throws {
        let status = try await value(TabNewsRoutes.status(), fixture: "status")
        #expect(status.updatedAt?.timeIntervalSince1970 == 1_792_587_605)
        #expect(status.dependencies?.database?.status == "healthy")
        #expect(status.dependencies?.database?.latency?.firstQuery == 1.2)
        #expect(status.dependencies?.webserver?.vercelRegion == "gru1")
        #expect(status.dependencies?.webserver?.awsRegion == nil)
    }

    @Test func aStatusOfUnavailableKeepsTheCode() async throws {
        let transport = StubTransport(
            status: 503, json: #"{"dependencies":{"database":{"status":"unhealthy"}}}"#)
        let error = await #expect(throws: TabNewsError.self) {
            try await TabNewsClient(transport: transport).send(TabNewsRoutes.status())
        }
        #expect(error == .status(503))
    }

    @Test func decodesTheVotesGraphWithTextAndNumberIds() async throws {
        let graph = try await value(TabNewsRoutes.votesGraph(), fixture: "votes-graph").votesGraph
        #expect(graph?.nodes?.count == 3)
        #expect(graph?.nodes?.last?.id == FlexibleValue("1"))
        #expect(graph?.edges?.last?.to == FlexibleValue("1"))
        #expect(graph?.edges?.first?.value == 3)
    }

    @Test func readsTheServerClockInMilliseconds() async throws {
        let clock = try await value(TabNewsRoutes.clock(), fixture: "clock")
        let date = try #require(clock.date)
        #expect(abs(date.timeIntervalSince1970 - 1_792_450_247.123) < 0.001)
    }

    @Test func readsTheCountOfAnyAnalyticsSeries() async throws {
        let points = try await value(TabNewsRoutes.analytics(.posts), fixture: "analytics-posts")
        #expect(points.map(\.date) == ["19/10", "20/10", "21/10"])
        #expect(points.map(\.count) == [41, 37, 9])
    }

    @Test func decodesTheModerationUserList() async throws {
        let users = try await value(TabNewsRoutes.users(), fixture: "users-list")
        #expect(users.first?.username == "devfulano")
        #expect(users.first?.email == nil)
    }

    @Test func aBannedUserIsNukedWithoutBalance() async throws {
        let user = try await value(
            try TabNewsRoutes.banUser(username: "spammer"), fixture: "user-nuked")
        #expect(user.features == [.nuked])
        #expect(user.tabcoins == nil)
    }

    @Test func decodesAFirewallEventWithFreeMetadata() async throws {
        let event = try await value(
            TabNewsRoutes.firewallEvent(id: "ev1"), fixture: "firewall-event")
        #expect(event.affected?.users?.first?.username == "spammer")
        #expect(event.affected?.contents == nil)
        let first = try #require(event.events?.first)
        #expect(first.type == .firewallBlockUsers)
        #expect(first.originatorUserId == nil)
        #expect(first.metadata?["fromRule"]?.string == "create:user")
        let second = try #require(event.events?.last)
        #expect(second.type == .unknown)
        #expect(second.metadata?["count"] == .number(1))
        #expect(second.metadata?["final"] == .bool(true))
    }
}
