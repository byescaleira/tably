import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

extension ContentModel {
    public var postReplyID: String? {
        guard let id = postID, canReply(to: id) else { return nil }
        return id
    }

    public func canReply(to id: String) -> Bool {
        Self.showsVoteControls && votable(id)?.acceptsActions == true
    }

    public func reply(to id: String) {
        guard canReply(to: id), let content = votable(id) else { return }
        composeRequest = .reply(parentID: id, author: content.reference.username)
    }

    public func takeComposeRequest() -> ComposeTarget? {
        defer { composeRequest = nil }
        return composeRequest
    }

    public var lastPublishedID: String? { session?.lastPublished?.id }

    public func insertPublished() async {
        guard let published = session?.lastPublished, let parentID = published.parentID,
            votable(parentID) != nil, commentPublications[published.id] == nil
        else { return }
        guard commentsPhase == .loaded else {
            await loadComments()
            focusedCommentID = commentPublications[published.id] == nil ? nil : published.id
            return
        }
        commentsRequest += 1
        let node = CommentNode.comment(published, replies: [])
        if parentID == publication?.id {
            comments.append(node)
        } else {
            comments = comments.map { $0.inserting(node, under: parentID) }
        }
        let document = MarkdownParser.parse(published.body ?? "")
        commentDocuments[published.id] = document
        commentPublications[published.id] = published
        languages[.comment(published.id)] = LanguageDetector.language(of: document.plainText)
        collapsed.remove(parentID)
        let count = (publication?.commentCount ?? 0) + 1
        publication?.commentCount = count
        focusedCommentID = published.id
    }

    public var commentTitle: String { String(appLocalized: "Add a Comment") }

    public var replyTitle: String { String(appLocalized: "Reply") }
}

extension CommentNode {
    func inserting(_ node: CommentNode, under parentID: String) -> CommentNode {
        switch self {
        case .comment(let content, let replies):
            id == parentID
                ? .comment(content, replies: replies + [node])
                : .comment(content, replies: replies.map { $0.inserting(node, under: parentID) })
        case .hidden(let id, let replies):
            id == parentID
                ? .hidden(id: id, replies: replies + [node])
                : .hidden(id: id, replies: replies.map { $0.inserting(node, under: parentID) })
        }
    }
}
