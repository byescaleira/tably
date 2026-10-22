import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

@MainActor
struct ContentOwnershipTests {
    private func model(username: String = "filipe") async throws -> (
        ContentModel, SessionModel, Calls
    ) {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([
                StubContent.comment(
                    "a", by: "filipe", replies: [StubContent.comment("b", by: "ana")])
            ]))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: username)
        let session = SessionModel(repositories: repositories)
        await session.apply(.signedIn)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session)
        await content.start()
        return (content, session, stub.calls)
    }

    @Test func onlyYourOwnContentCanBeEditedOrDeleted() async throws {
        let (content, _, _) = try await model()
        #expect(content.ownPostID == "1")
        #expect(content.isOwn("a"))
        #expect(!content.isOwn("b"))
        content.edit("1")
        #expect(content.composeRequest == .edit(StubContent.reference))
        content.edit("a")
        #expect(
            content.composeRequest
                == .edit(PublicationReference(username: "filipe", slug: "c-a"), isComment: true))
        let (other, _, _) = try await model(username: "ana")
        #expect(other.ownPostID == nil)
        other.edit("1")
        #expect(other.composeRequest == nil)
    }

    @Test func deletingACommentKeepsItsReplies() async throws {
        let (content, _, _) = try await model()
        let before = content.publication?.commentCount ?? 0
        content.confirmDeletion(of: "a")
        #expect(content.isConfirmingDeletion)
        #expect(content.deleteGuideTitle == String(appLocalized: "Delete This Comment?"))
        await content.deletePending()
        let rows = content.commentRows(maximumIndent: 4)
        #expect(rows.map(\.id) == ["a", "b"])
        #expect(rows.first?.isRemoved == true)
        #expect(content.publication?.commentCount == max(before - 1, 0))
        #expect(!content.isConfirmingDeletion)
    }

    @Test func deletingThePostLeavesTheScreen() async throws {
        let (content, _, _) = try await model()
        content.confirmDeletion(of: "1")
        #expect(content.deleteGuideTitle == String(appLocalized: "Delete This Post?"))
        await content.deletePending()
        #expect(content.isPostDeleted)
        #expect(content.isUnavailable)
    }

    @Test func aFailedDeletionStaysOpenAndSaysWhy() async throws {
        let (content, _, calls) = try await model()
        calls.fail()
        content.confirmDeletion(of: "a")
        await content.deletePending()
        #expect(content.isConfirmingDeletion)
        #expect(content.deleteGuideMessage == TablyError.offline.errorDescription)
        content.cancelDeletion()
        #expect(!content.isConfirmingDeletion)
    }

    @Test func anEditShowsUpInPlace() async throws {
        let (content, session, _) = try await model()
        var edited = try #require(content.publication)
        edited.title = "Título novo"
        edited.body = "# Novo"
        session.didEdit(edited)
        content.applyEdited()
        #expect(content.title == "Título novo")
        #expect(content.document?.blocks.first == .heading(level: 1, content: [.text("Novo")]))
        var comment = Publication(
            id: "a", reference: PublicationReference(username: "filipe", slug: "c-a"))
        comment.body = "Corrigido"
        session.didEdit(comment)
        content.applyEdited()
        let row = try #require(content.commentRows(maximumIndent: 4).first)
        #expect(content.document(of: row)?.translatableTexts == ["Corrigido"])
    }
}
