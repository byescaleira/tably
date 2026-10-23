import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureContent

@MainActor
struct CommentTreeTests {
    private func chain(_ depth: Int) -> CommentNode {
        (1..<depth).reversed().reduce(StubContent.comment("c\(depth)", by: "u\(depth)")) {
            reply, level in
            StubContent.comment("c\(level)", by: "u\(level)", replies: [reply])
        }
    }

    private func model(comments: [CommentNode], post: Publication = StubContent.post()) async throws
        -> ContentModel
    {
        var stub = StubContent(result: .success(post))
        stub.commentsResult = .success(comments)
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories())
        await content.load()
        await content.loadComments()
        return content
    }

    @Test func flattensTheTreeInOrderWithIndent() async throws {
        let content = try await model(comments: [
            StubContent.comment(
                "a", by: "ana", replies: [StubContent.comment("b", by: "bia")]),
            StubContent.comment("c", by: "caio"),
        ])
        let rows = content.commentRows(maximumIndent: ContentModel.maximumIndent)
        #expect(rows.map(\.id) == ["a", "b", "c"])
        #expect(rows.map(\.depth) == [0, 1, 0])
        #expect(content.commentCount == 3)
        #expect(content.commentsTitle == String(appLocalized: "Comments"))
        #expect(content.commentsFooter != nil)
        #expect(!content.hasNoComments)
        #expect(content.document(of: rows[0])?.blocks.isEmpty == false)
        #expect(rows[0].authorSymbol == "a.circle.fill")
        #expect(rows[0].bylineDetails == rows[0].details.map { "· \($0)" })
    }

    @Test func deepRepliesStopIndentingAndSayWhoTheyAnswer() async throws {
        let content = try await model(comments: [chain(7)])
        let rows = content.commentRows(maximumIndent: 4)
        #expect(rows.map(\.depth) == [0, 1, 2, 3, 4, 4, 4])
        #expect(rows[4].replyingTo == nil)
        #expect(rows[5].replyingTo == "u5")
        #expect(rows[6].replyingText == String(appLocalized: "Replying to @\("u6")"))
        #expect(rows[6].accessibilityLabel.contains(rows[6].replyingText ?? "-"))
        #expect(!rows[6].accessibilityLabel.contains(" · "))
        #expect(ContentModel.maximumIndent(isAccessibilitySize: false) == 4)
        #expect(ContentModel.maximumIndent(isAccessibilitySize: true) == 2)
        let accessible = content.commentRows(maximumIndent: ContentModel.accessibleMaximumIndent)
        #expect(accessible.map(\.depth).max() == 2)
        #expect(accessible[3].replyingTo == "u3")
    }

    @Test func collapsingHidesTheRepliesAndCountsThem() async throws {
        let content = try await model(comments: [chain(4)])
        content.toggle("c2")
        let rows = content.commentRows(maximumIndent: 4)
        #expect(rows.map(\.id) == ["c1", "c2"])
        #expect(rows[1].isCollapsed)
        #expect(rows[1].hiddenReplies == 2)
        #expect(rows[1].hiddenText == String(appLocalized: "\(2) replies hidden"))
        #expect(rows[1].accessibilityLabel.contains(rows[1].hiddenText ?? "-"))
        content.toggle("c2")
        #expect(content.commentRows(maximumIndent: 4).count == 4)
    }

    @Test func aRemovedCommentKeepsItsReplies() async throws {
        let content = try await model(comments: [
            .hidden(id: "gone", replies: [StubContent.comment("r", by: "rui")])
        ])
        let rows = content.commentRows(maximumIndent: 4)
        #expect(rows.map(\.id) == ["gone", "r"])
        #expect(rows[0].isRemoved)
        #expect(rows[0].authorText == String(appLocalized: "Comment removed"))
        #expect(rows[0].details == nil)
        #expect(rows[0].bylineDetails == nil)
        #expect(rows[0].authorSymbol == "person.crop.circle.badge.xmark")
        #expect(content.tabcoins(of: "r") == 1)
        #expect(content.commentCount == 1)
    }

    @Test func noCommentsSaysSo() async throws {
        let content = try await model(comments: [])
        #expect(content.hasNoComments)
        #expect(content.emptyCommentsText == String(appLocalized: "No comments yet"))
        #expect(content.commentsFooter == nil)
        #expect(!content.isLoadingComments)
    }

    @Test func failedCommentsKeepThePost() async throws {
        var stub = StubContent(result: .success(StubContent.post()))
        stub.commentsResult = .failure(.offline)
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories())
        await content.load()
        await content.loadComments()
        #expect(content.phase == .loaded)
        #expect(content.commentsFailure == .offline)
        #expect(!content.hasNoComments)
        #expect(!content.commentsFailureDescription.isEmpty)
    }

    @Test func anUnavailablePostDoesNotLoadComments() async throws {
        let content = try await model(
            comments: [StubContent.comment("a", by: "ana")],
            post: StubContent.post(status: .deleted))
        #expect(content.comments.isEmpty)
    }

    @Test func aCommentPointsToTheWholeDiscussion() async throws {
        var comment = StubContent.post()
        comment.parentID = "root"
        comment.title = nil
        var stub = StubContent(result: .success(comment))
        stub.rootResult = .success(StubContent.post())
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories())
        await content.load()
        #expect(content.isComment)
        #expect(content.title == String(appLocalized: "Comment by \("filipe")"))
        #expect(content.bylineAuthor == nil)
        #expect(await content.discussionRoot() == StubContent.reference)
        #expect(!content.isOpeningDiscussion)
        #expect(content.discussionErrorText == nil)
    }

    @Test func aMissingDiscussionSaysWhy() async throws {
        var comment = StubContent.post()
        comment.parentID = "root"
        var stub = StubContent(result: .success(comment))
        stub.rootResult = .failure(.offline)
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories())
        await content.load()
        #expect(await content.discussionRoot() == nil)
        #expect(content.discussionErrorText == TablyError.offline.errorDescription)
    }

    @Test func commentsStartLoadingWithoutClaimingThereAreNone() async throws {
        let stub = StubContent(result: .success(StubContent.post()))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories())
        await content.load()
        #expect(content.isLoadingComments)
        #expect(!content.hasNoComments)
        #expect(content.commentsFooter == nil)
    }

    @Test func listeningReadsTheVisibleCommentsInOrder() async throws {
        let content = try await model(comments: [
            StubContent.comment(
                "a", by: "ana", replies: [StubContent.comment("b", by: "bia")]),
            StubContent.comment("c", by: "caio", replies: [StubContent.comment("d", by: "davi")]),
        ])
        content.toggle("c")
        #expect(content.speechComments.map(\.author) == ["ana", "bia", "caio"])
        #expect(content.speechComments.map(\.isReply) == [false, true, false])
        let script = try #require(content.makeSpeechScript())
        let first = try #require(script.firstComment)
        #expect(script.lines[first].text == "3 comentários.")
        #expect(script.lines.contains { $0.text == "bia respondeu." && $0.isComment })
        #expect(!script.lines[..<first].contains { $0.isComment })
    }
}
