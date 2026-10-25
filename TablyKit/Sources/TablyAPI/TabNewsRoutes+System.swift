import Foundation

extension TabNewsRoutes {
    public static func sponsored(_ query: SponsoredQuery = SponsoredQuery()) -> Endpoint<
        [AdPayload]
    > {
        Endpoint(.get, ["sponsored-beta"], query: query.items)
    }

    public static func status() -> Endpoint<StatusPayload> {
        Endpoint(.get, ["status"])
    }

    public static func votesGraph() -> Endpoint<VotesGraphPayload> {
        Endpoint(.get, ["status", "votes"])
    }

    public static func clock() -> Endpoint<ClockPayload> {
        Endpoint(.get, ["swr"])
    }

    public static func analytics(_ series: AnalyticsSeries) -> Endpoint<[AnalyticsPayload]> {
        Endpoint(.get, ["analytics", series.rawValue])
    }

    public static func users(_ query: PageQuery = PageQuery()) -> Endpoint<[UserPayload]> {
        Endpoint(.get, ["users"], query: query.items)
    }

    public static func banUser(username: String) throws -> Endpoint<UserPayload> {
        try Endpoint(.delete, ["users", username], body: BanBody())
    }

    public static func pendingMigrations() -> Endpoint<[MigrationPayload]> {
        Endpoint(.get, ["migrations"])
    }

    public static func runMigrations() -> Endpoint<[MigrationPayload]> {
        Endpoint(.post, ["migrations"])
    }

    public static func firewallEvent(id: String) -> Endpoint<FirewallEventPayload> {
        Endpoint(.get, ["events", "firewall", id])
    }

    public static func reviewFirewall(id: String, _ action: FirewallReview) throws
        -> Endpoint<FirewallEventPayload>
    {
        try Endpoint(
            .post, ["moderations", "review_firewall", id], body: FirewallReviewBody(action: action))
    }
}

struct BanBody: Encodable, Sendable {
    let banType = "nuke"
}
