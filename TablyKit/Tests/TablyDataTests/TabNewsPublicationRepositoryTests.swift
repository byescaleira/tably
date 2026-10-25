import Foundation
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct TabNewsPublicationRepositoryTests {
    private let reference = PublicationReference(username: "rafaelescaleira", slug: "post")

    private func repository(_ transport: ScriptedTransport, session: FakeSession = FakeSession())
        -> TabNewsPublicationRepository
    {
        TabNewsPublicationRepository(gateway: Fixture.gateway(transport, session: session))
    }

    @Test func readsTheFeedPageWithItsTotals() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/contents": try .fixture(
                "contents-relevant",
                headers: [
                    "X-Pagination-Total-Rows": "42",
                    "Link": #"<https://www.tabnews.com.br/api/v1/contents?page=2>; rel="next""#,
                ])
        ])
        let page = try await repository(transport).feed(FeedQuery())
        #expect(page.items.count == 2)
        #expect(page.nextPage == 2)
        #expect(page.totalCount == 42)
        let query = try #require(await transport.requests.first?.url?.query())
        #expect(query == "strategy=relevant&with_root=true&with_children=false&page=1&per_page=30")
    }

    @Test func readsAPersonsPublications() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/contents/devfulano": try .fixture("contents-relevant")
        ])
        let page = try await repository(transport).contents(
            of: "devfulano", FeedQuery(scope: .everything))
        #expect(page.items.count == 2)
        #expect(page.nextPage == nil)
    }

    @Test func readsThePublicationAndItsComments() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/contents/rafaelescaleira/post": try .fixture("content"),
            "GET /api/v1/contents/rafaelescaleira/post/children": try .fixture("content-children"),
        ])
        let repository = repository(transport)
        #expect(try await repository.publication(reference).body?.hasPrefix("## Começo") == true)
        #expect(try await repository.comments(of: reference).map(\.visibleCount) == [2, 1])
    }

    @Test func aStrippedParentIsMissing() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/contents/rafaelescaleira/post/parent": try .fixture(
                "content-parent-stripped")
        ])
        await #expect(throws: TablyError.missingRecord) {
            try await repository(transport).parent(of: reference)
        }
    }

    @Test func votesWithTheSessionAndReturnsTheNewTotals() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/contents/rafaelescaleira/post/tabcoins": try .fixture(
                "tabcoins", status: 201)
        ])
        let totals = try await repository(transport, session: FakeSession(token: "token"))
            .vote(reference, .down)
        #expect(totals == TabcoinTotals(balance: 13, credit: 15, debit: -2))
        let request = try #require(await transport.requests.first)
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=token")
        let body = String(decoding: try #require(request.httpBody), as: UTF8.self)
        #expect(body == #"{"transaction_type":"debit"}"#)
    }

    @Test(arguments: [
        ("error-vote-limit", 400, TablyError.voteLimit),
        ("error-vote-balance", 422, .notEnoughTabcoins),
        ("error-vote-own", 422, .ownContent),
    ])
    func aRefusedVoteSaysWhy(fixture: String, status: Int, expected: TablyError) async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/contents/rafaelescaleira/post/tabcoins": try .fixture(
                fixture, status: status)
        ])
        await #expect(throws: expected) {
            try await repository(transport, session: FakeSession(token: "token"))
                .vote(reference, .up)
        }
    }

    @Test func aTabNewsDraftIsSentAsDraftAndPublishedLater() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/contents": try .fixture("content", status: 201),
            "PATCH /api/v1/contents/rafaelescaleira/post": try .fixture("content"),
        ])
        let repository = repository(transport, session: FakeSession(token: "token"))
        _ = try await repository.publish(
            PublicationDraft(title: "Título", body: "Texto", status: .draft))
        _ = try await repository.edit(
            reference, with: PublicationDraft(title: "Título", body: "Texto"))
        let bodies = await transport.requests.map {
            String(decoding: $0.httpBody ?? Data(), as: UTF8.self)
        }
        #expect(bodies.first?.contains(#""status":"draft""#) == true)
        #expect(bodies.last?.contains(#""status":"published""#) == true)
    }

    @Test func aVoteRefusedForAnotherReasonKeepsTheServerMessage() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/contents/rafaelescaleira/post/tabcoins": try .fixture(
                "error-validation", status: 400)
        ])
        await #expect(throws: TablyError.rejected("\"slug\" deve conter no mínimo 1 caractere.")) {
            try await repository(transport, session: FakeSession(token: "token"))
                .vote(reference, .up)
        }
    }

    @Test func anInvalidDraftNeverLeavesTheDevice() async throws {
        let transport = ScriptedTransport()
        await #expect(throws: TablyError.onSave) {
            try await repository(transport).publish(PublicationDraft(body: "Sem título"))
        }
        #expect(await transport.requests.isEmpty)
    }

    @Test func deletingSendsTheDeletedStatus() async throws {
        let transport = ScriptedTransport([
            "PATCH /api/v1/contents/rafaelescaleira/post": try .fixture("content")
        ])
        try await repository(transport, session: FakeSession(token: "token")).delete(reference)
        let body = try #require(await transport.requests.first?.httpBody)
        #expect(String(decoding: body, as: UTF8.self) == #"{"status":"deleted"}"#)
    }

    @Test func anExpiredSessionIsForgotten() async throws {
        let cleared = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly"
        let transport = ScriptedTransport([
            "POST /api/v1/contents/rafaelescaleira/post/tabcoins": try .fixture(
                "error-unauthorized", status: 401, headers: ["Set-Cookie": cleared])
        ])
        let session = FakeSession(token: "old")
        await #expect(throws: TablyError.sessionExpired) {
            try await repository(transport, session: session).vote(reference, .up)
        }
        #expect(await session.expired)
        #expect(await session.current == nil)
    }

    @Test func aRenewedCookieIsKept() async throws {
        let renewed = "session_id=fresh; Max-Age=2592000; Path=/; HttpOnly"
        let transport = ScriptedTransport([
            "GET /api/v1/contents/rafaelescaleira/post": try .fixture(
                "content", headers: ["Set-Cookie": renewed])
        ])
        let session = FakeSession(token: "old")
        _ = try await repository(transport, session: session).publication(reference)
        #expect(await session.current == "fresh")
    }

    @Test func offlineIsReportedAsOffline() async throws {
        let transport = ScriptedTransport(failure: URLError(.notConnectedToInternet))
        await #expect(throws: TablyError.offline) {
            try await repository(transport).feed(FeedQuery())
        }
    }

    @Test func readsAPersonAndMissesAnUnknownOne() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/users/devfulano": try .fixture("user-public"),
            "GET /api/v1/users/ninguem": .json(
                #"{"name":"NotFoundError","message":"O \"username\" informado não foi encontrado no sistema.","status_code":404,"key":"username"}"#,
                status: 404),
        ])
        let people = TabNewsPersonRepository(gateway: Fixture.gateway(transport))
        #expect(try await people.person(username: "devfulano").username == "devfulano")
        await #expect(throws: TablyError.missingRecord) {
            try await people.person(username: "ninguem")
        }
    }
}
