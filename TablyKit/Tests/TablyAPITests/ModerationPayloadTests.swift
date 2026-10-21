import Foundation
import TablyAPI
import Testing

struct ModerationPayloadTests {
    private func value<Value>(
        _ endpoint: Endpoint<Value>, json: String, headers: [String: String] = [:]
    ) async throws -> TabNewsResponse<Value> {
        let transport = StubTransport(headers: headers, json: json)
        return try await TabNewsClient(transport: transport).send(endpoint)
    }

    @Test(arguments: [TabNewsRoutes.pendingMigrations(), TabNewsRoutes.runMigrations()])
    func decodesMigrationsFromBothRoutes(endpoint: Endpoint<[MigrationPayload]>) async throws {
        let transport = try StubTransport(fixture: "migrations")
        let migrations = try await TabNewsClient(transport: transport).send(endpoint).value
        let migration = try #require(migrations.first)
        #expect(
            migration.name == "1742688128056_alter-table-activate-account-tokens-add-column-email")
        #expect(migration.path?.hasSuffix(".js") == true)
        #expect(migration.timestamp == FlexibleValue("1742688128056"))
    }

    @Test(arguments: [
        (AnalyticsSeries.comments, #"[{"date":"21/10","respostas":120}]"#, 120),
        (.signups, #"[{"date":"21/10","cadastros":7}]"#, 7),
    ])
    func readsTheCountOfTheOtherSeries(series: AnalyticsSeries, json: String, count: Int)
        async throws
    {
        let points = try await value(TabNewsRoutes.analytics(series), json: json).value
        #expect(points.first?.count == count)
        #expect(points.first?.date == "21/10")
    }

    @Test func pagesTheModerationUserList() async throws {
        let link = [
            #"<https://www.tabnews.com.br/api/v1/users?page=1&per_page=30>; rel="first""#,
            #"<https://www.tabnews.com.br/api/v1/users?page=2&per_page=30>; rel="next""#,
            #"<https://www.tabnews.com.br/api/v1/users?page=5&per_page=30>; rel="last""#,
        ].joined(separator: ", ")
        let response = try await value(
            TabNewsRoutes.users(), json: "[]",
            headers: ["Link": link, "X-Pagination-Total-Rows": "140"])
        #expect(response.page == PageInfo(totalRows: 140, first: 1, next: 2, last: 5))
    }

    @Test func confirmsAFirewallEvent() throws {
        let request = try TabNewsClient(transport: StubTransport()).request(
            for: try TabNewsRoutes.reviewFirewall(id: "ev1", .confirm), session: "token")
        let body = String(decoding: try #require(request.httpBody), as: UTF8.self)
        #expect(body == #"{"action":"confirm"}"#)
    }

    @Test func decodesAnyJSONShapeInTheMetadata() async throws {
        let json = #"""
            {"events":[{"metadata":{"users":["a","b"],"username":{"old":"x","new":"y"},"reason":null,"amount":2.5}}]}
            """#
        let event = try await value(TabNewsRoutes.firewallEvent(id: "ev1"), json: json).value
        let metadata = try #require(event.events?.first?.metadata)
        #expect(metadata["users"] == .array([.string("a"), .string("b")]))
        #expect(metadata["username"]?["new"]?.string == "y")
        #expect(metadata["reason"] == .null)
        #expect(metadata["amount"] == .number(2.5))
        #expect(metadata["missing"] == nil)
    }
}
