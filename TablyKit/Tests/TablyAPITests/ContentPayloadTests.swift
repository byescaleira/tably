import Foundation
import TablyAPI
import Testing

struct ContentPayloadTests {
    private func send<Value>(
        _ endpoint: Endpoint<Value>, fixture: String, status: Int = 200,
        headers: [String: String] = [:]
    ) async throws -> TabNewsResponse<Value> {
        let transport = try StubTransport(status: status, headers: headers, fixture: fixture)
        return try await TabNewsClient(transport: transport).send(endpoint)
    }

    @Test func decodesTheFeedWithoutBodiesAndWithItsPage() async throws {
        let response = try await send(
            TabNewsRoutes.contents(), fixture: "contents-relevant",
            headers: ["X-Pagination-Total-Rows": "42"])
        #expect(response.value.count == 2)
        let first = try #require(response.value.first)
        #expect(first.title == "Como aprendi Swift em 30 dias")
        #expect(first.body == nil)
        #expect(first.parentId == nil)
        #expect(first.status == .published)
        #expect(first.type == .content)
        #expect(first.tabcoins == 12)
        #expect(first.tabcoinsDebit == -2)
        #expect(first.childrenDeepCount == 3)
        #expect(response.value.last?.sourceUrl == "https://exemplo.com.br/app")
        #expect(response.page?.totalRows == 42)
    }

    @Test func decodesTheFullPostWithItsMarkdown() async throws {
        let content = try await send(
            TabNewsRoutes.content(
                username: "rafaelescaleira", slug: "como-aprendi-swift-em-30-dias"),
            fixture: "content"
        ).value
        #expect(content.body?.hasPrefix("## Começo") == true)
        #expect(content.ownerUsername == "rafaelescaleira")
        #expect(content.publishedAt != nil)
        #expect(content.deletedAt == nil)
    }

    @Test func decodesTheCommentTreeWithPlaceholders() async throws {
        let tree = try await send(
            TabNewsRoutes.children(
                username: "rafaelescaleira", slug: "como-aprendi-swift-em-30-dias"),
            fixture: "content-children"
        ).value
        #expect(tree.count == 2)
        #expect(tree.first?.children?.first?.body == "A documentação oficial da Apple.")
        #expect(tree.first?.children?.first?.children == [])
        let placeholder = try #require(tree.last)
        #expect(placeholder.body == nil)
        #expect(placeholder.ownerUsername == nil)
        #expect(placeholder.status == nil)
        #expect(placeholder.childrenDeepCount == 1)
        #expect(placeholder.children?.first?.ownerUsername == "devciclana")
    }

    @Test func aCreatedContentHasNoDescendantCount() async throws {
        let created = try await send(
            try TabNewsRoutes.createContent(NewContentBody(parentId: "p", body: "Obrigado")),
            fixture: "content-created", status: 201
        )
        #expect(created.status == 201)
        #expect(created.value.childrenDeepCount == nil)
        #expect(created.value.parentId == "6f1a2b3c-4d5e-4f60-8a9b-0c1d2e3f4a5b")
    }

    @Test func anUnpublishedParentComesStripped() async throws {
        let parent = try await send(
            TabNewsRoutes.parent(username: "devciclana", slug: "resposta"),
            fixture: "content-parent-stripped"
        ).value
        #expect(parent.status == .deleted)
        #expect(parent.title == nil)
        #expect(parent.body == nil)
        #expect(parent.ownerUsername == nil)
        #expect(parent.deletedAt != nil)
    }

    @Test func decodesTheNewTotalsAfterAVote() async throws {
        let totals = try await send(
            try TabNewsRoutes.rateContent(username: "user", slug: "post", .credit),
            fixture: "tabcoins", status: 201
        ).value
        #expect(totals.tabcoins == 13)
        #expect(totals.tabcoinsCredit == 15)
        #expect(totals.tabcoinsDebit == -2)
    }

    @Test func unknownStatusAndTypeFallBack() async throws {
        let transport = StubTransport(json: #"{"status":"pitch_review","type":"pitch"}"#)
        let content = try await TabNewsClient(transport: transport).send(
            TabNewsRoutes.content(username: "user", slug: "post")
        ).value
        #expect(content.status == .unknown)
        #expect(content.type == .unknown)
    }
}
