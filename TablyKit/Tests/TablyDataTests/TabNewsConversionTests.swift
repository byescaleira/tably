import Foundation
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct TabNewsConversionTests {
    @Test func convertsAPublishedPost() async throws {
        let payload = try await Fixture.payload(ContentPayload.self, "content")
        let publication = try #require(TabNewsConversion.publication(payload))
        #expect(
            publication.reference
                == PublicationReference(
                    username: "rafaelescaleira", slug: "como-aprendi-swift-em-30-dias"))
        #expect(publication.title == "Como aprendi Swift em 30 dias")
        #expect(publication.status == .published)
        #expect(publication.kind == .content)
        #expect(publication.tabcoins == TabcoinTotals(balance: 12, credit: 14, debit: -2))
        #expect(publication.commentCount == 3)
        #expect(publication.sourceURL == nil)
        #expect(!publication.isComment)
    }

    @Test(arguments: [
        #"{"slug":"a","owner_username":"b"}"#, #"{"id":"1","owner_username":"b"}"#,
        #"{"id":"1","slug":"a"}"#,
    ])
    func dropsAPublicationWithoutIdSlugOrOwner(json: String) async throws {
        let payload = try await Fixture.decode(ContentPayload.self, json: json)
        #expect(TabNewsConversion.publication(payload) == nil)
    }

    @Test func keepsHiddenCommentsSoTheirRepliesStay() async throws {
        let payloads = try await Fixture.payload([ContentPayload].self, "content-children")
        let tree = payloads.compactMap(TabNewsConversion.comment)
        #expect(tree.count == 2)
        #expect(tree.first?.content?.reference.username == "devfulano")
        #expect(tree.first?.replies.first?.content?.body == "A documentação oficial da Apple.")
        guard case .hidden(let id, let replies) = tree.last else {
            Issue.record("Expected a hidden comment, got \(String(describing: tree.last))")
            return
        }
        #expect(id == "c1000000-0000-4000-8000-000000000003")
        #expect(replies.first?.content?.reference.username == "devciclana")
    }

    @Test func buildsAPageFromThePayloadsAndTheHeaders() async throws {
        let payloads = try await Fixture.payload([ContentPayload].self, "contents-relevant")
        let page = TabNewsConversion.page(
            payloads, info: PageInfo(totalRows: 42, next: 3), query: FeedQuery(page: 2))
        #expect(page.items.count == 2)
        #expect(page.page == 2)
        #expect(page.nextPage == 3)
        #expect(page.totalCount == 42)
        #expect(page.source == .network)
        #expect(page.items.last?.sourceURL == URL(string: "https://exemplo.com.br/app"))
    }

    @Test func translatesFeaturesIntoCapabilities() async throws {
        let payload = try await Fixture.payload(UserPayload.self, "user-self")
        let account = try #require(TabNewsConversion.account(payload))
        #expect(account.capabilities == [.post, .comment, .edit, .vote, .editProfile])
        #expect(account.email == "rafael@exemplo.com.br")
        #expect(account.person.tabcoins == 120)
        #expect(account.person.bio == "Dev iOS. Escrevo sobre Swift.")
    }

    @Test(arguments: [
        ([UserFeature.updateOthersContent], Set<Capability>([.moderate])),
        ([UserFeature.banUser, .nuked], Set<Capability>([.moderate, .nuked])),
        ([UserFeature.readActivationToken, .unknown], Set<Capability>()),
    ])
    func moderationAndBansBecomeCapabilities(features: [UserFeature], expected: Set<Capability>) {
        #expect(TabNewsConversion.capabilities(features) == expected)
    }

    @Test(arguments: [
        (FeedQuery.Scope.posts, true, false), (.comments, false, true), (.everything, true, true),
    ])
    func asksForTheRightKindOfPublication(scope: FeedQuery.Scope, root: Bool, children: Bool) {
        let query = TabNewsConversion.listQuery(FeedQuery(order: .new, scope: scope, page: 2))
        #expect(
            query
                == ContentListQuery(
                    strategy: .new, withRoot: root, withChildren: children, page: 2, perPage: 30))
    }

    @Test func sendsATrimmedPostAndACommentWithoutTitle() {
        let post = TabNewsConversion.newContent(
            PublicationDraft(title: " Olá ", body: " Texto \n", sourceURL: " "))
        #expect(post == NewContentBody(title: "Olá", body: "Texto", status: .published))
        let comment = TabNewsConversion.newContent(
            PublicationDraft(parentID: "root", title: "ignorado", body: "Concordo"))
        #expect(comment == NewContentBody(parentId: "root", body: "Concordo", status: .published))
    }

    @Test func editingWithoutALinkRemovesTheOldOne() {
        let edit = TabNewsConversion.update(PublicationDraft(title: "Olá", body: "Novo"))
        #expect(edit.removesSourceUrl)
        #expect(edit.title == "Olá")
        let linked = TabNewsConversion.update(
            PublicationDraft(title: "Olá", body: "Novo", sourceURL: "https://a.com"))
        #expect(!linked.removesSourceUrl)
        #expect(linked.sourceUrl == "https://a.com")
    }
}
