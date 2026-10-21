import Foundation
import TablyDomain
import Testing

struct PublicationTests {
    private let reference = PublicationReference(username: "rafaelescaleira", slug: "post")

    @Test func aContentWithAParentIsAComment() {
        var content = Publication(id: "c1", reference: reference)
        #expect(!content.isComment)
        content.parentID = "root"
        #expect(content.isComment)
    }

    @Test(arguments: [
        (Publication.Status.published, Publication.Kind.content, true),
        (.published, .ad, true),
        (.published, .unknown, false),
        (.draft, .content, false),
        (.deleted, .content, false),
        (.unknown, .content, false),
    ])
    func onlyPublishedKnownContentAcceptsActions(
        status: Publication.Status, kind: Publication.Kind, accepts: Bool
    ) {
        let content = Publication(id: "c1", reference: reference, status: status, kind: kind)
        #expect(content.acceptsActions == accepts)
    }

    @Test func countsOnlyVisibleCommentsInTheTree() {
        let reply = Publication(
            id: "r1", reference: PublicationReference(username: "a", slug: "r1"))
        let other = Publication(
            id: "r2", reference: PublicationReference(username: "b", slug: "r2"))
        let tree: [CommentNode] = [
            .comment(reply, replies: [.comment(other, replies: [])]),
            .hidden(id: "gone", replies: [.comment(other, replies: [])]),
        ]
        #expect(tree.map(\.visibleCount) == [2, 1])
        #expect(tree.last?.content == nil)
        #expect(tree.last?.id == "gone")
        #expect(tree.first?.replies.first?.id == "r2")
    }
}
