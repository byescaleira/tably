import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

@MainActor
struct ContentReplyTests {
    private func model(signedIn: Bool = true) async throws -> (ContentModel, SessionModel) {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([StubContent.comment("a", by: "ana")]))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: "leitora")
        let session = SessionModel(repositories: repositories)
        await session.apply(signedIn ? .signedIn : .signedOut)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session)
        await content.start()
        return (content, session)
    }

    private func published(_ id: String, under parentID: String) -> Publication {
        var comment = Publication(
            id: id, reference: PublicationReference(username: "leitora", slug: "c-\(id)"))
        comment.parentID = parentID
        comment.body = "Resposta nova"
        return comment
    }

    @Test func replyingOpensTheComposerForThatComment() async throws {
        let (content, _) = try await model()
        #expect(content.postReplyID == "1")
        content.reply(to: "a")
        #expect(content.composeRequest == .reply(parentID: "a", author: "ana"))
        #expect(content.takeComposeRequest() == .reply(parentID: "a", author: "ana"))
        #expect(content.composeRequest == nil)
    }

    @Test func withoutAnAccountTheReplyGoesThroughSignIn() async throws {
        let (content, _) = try await model(signedIn: false)
        content.reply(to: "1")
        #expect(content.accountRequest == 0)
        #expect(content.isSignedIn == false)
        #expect(content.composeRequest == .reply(parentID: "1", author: "filipe"))
    }

    @Test func aReplyWhileTheCommentsFailedReloadsThem() async throws {
        let stub = StubContent(
            result: .success(StubContent.post()), commentsResult: .failure(.offline))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: "leitora")
        let session = SessionModel(repositories: repositories)
        await session.apply(.signedIn)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session)
        await content.start()
        session.didPublish(published("z", under: "1"))
        await content.insertPublished()
        #expect(content.commentsFailure == .offline)
        #expect(content.focusedCommentID == nil)
    }

    @Test func aPublishedReplyJoinsTheTreeOnce() async throws {
        let (content, session) = try await model()
        let before = content.publication?.commentCount ?? 0
        content.toggle("a")
        session.didPublish(published("b", under: "a"))
        await content.insertPublished()
        await content.insertPublished()
        let rows = content.commentRows(maximumIndent: 4)
        #expect(rows.map(\.id) == ["a", "b"])
        #expect(rows.last?.depth == 1)
        #expect(content.focusedCommentID == "b")
        #expect(content.publication?.commentCount == before + 1)
        #expect(content.document(of: rows[1]) != nil)
    }

    @Test func aCommentOnThePostGoesToTheEnd() async throws {
        let (content, session) = try await model()
        session.didPublish(published("c", under: "1"))
        await content.insertPublished()
        #expect(content.commentRows(maximumIndent: 4).map(\.id) == ["a", "c"])
    }

    @Test func aReplyFromAnotherThreadIsIgnored() async throws {
        let (content, session) = try await model()
        session.didPublish(published("x", under: "elsewhere"))
        await content.insertPublished()
        #expect(content.commentRows(maximumIndent: 4).map(\.id) == ["a"])
        #expect(content.focusedCommentID == nil)
    }
}
