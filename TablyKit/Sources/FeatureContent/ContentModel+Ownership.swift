import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

extension ContentModel {
    public func isOwn(_ id: String) -> Bool {
        guard Self.showsVoteControls,
            let username = previewOwner ?? session?.account?.person.username,
            let content = votable(id), content.acceptsActions
        else { return false }
        return content.reference.username == username
    }

    public var ownPostID: String? {
        guard let id = postID, isOwn(id) else { return nil }
        return id
    }

    public func edit(_ id: String) {
        guard isOwn(id), let content = votable(id) else { return }
        composeRequest = .edit(content.reference, isComment: content.isComment)
    }

    public var isConfirmingDeletion: Bool {
        get { pendingDeletionID != nil }
        set { if !newValue, !isDeleting { pendingDeletionID = nil } }
    }

    public func confirmDeletion(of id: String) {
        guard isOwn(id) else { return }
        deletionError = nil
        pendingDeletionID = id
    }

    public func cancelDeletion() {
        guard !isDeleting else { return }
        pendingDeletionID = nil
        deletionError = nil
    }

    public func deletePending() async {
        guard let id = pendingDeletionID, !isDeleting, let content = votable(id) else { return }
        isDeleting = true
        deletionError = nil
        defer { isDeleting = false }
        do {
            try await repositories.publications.delete(content.reference)
        } catch is CancellationError {
            return
        } catch {
            deletionError = error as? TablyError ?? .onRemove
            return
        }
        pendingDeletionID = nil
        if id == publication?.id {
            publication?.status = .deleted
            isPostDeleted = true
        } else {
            removeComment(id)
        }
    }

    public var lastEdited: Publication? { session?.lastEdited }

    public func applyEdited() {
        guard let edited = session?.lastEdited, votable(edited.id) != nil else { return }
        let document = MarkdownParser.parse(edited.body ?? "")
        if edited.id == publication?.id {
            publication?.title = edited.title
            publication?.body = edited.body
            publication?.sourceURL = edited.sourceURL
            let updatedAt = edited.updatedAt ?? publication?.updatedAt
            publication?.updatedAt = updatedAt
            self.document = document
            languages[.post] = LanguageDetector.language(
                of: (edited.title ?? "") + "\n" + document.plainText)
            forgetTranslation(of: .post)
        } else {
            commentsRequest += 1
            commentPublications[edited.id]?.body = edited.body
            commentPublications[edited.id]?.updatedAt = edited.updatedAt
            commentDocuments[edited.id] = document
            languages[.comment(edited.id)] = LanguageDetector.language(of: document.plainText)
            forgetTranslation(of: .comment(edited.id))
        }
    }

    private func removeComment(_ id: String) {
        commentsRequest += 1
        comments = comments.map { $0.removing(id) }
        commentPublications[id] = nil
        commentDocuments[id] = nil
        let count = max((publication?.commentCount ?? 1) - 1, 0)
        publication?.commentCount = count
    }

    public var editTitle: String { String(appLocalized: "Edit") }

    public var deleteTitle: String { String(appLocalized: "Delete") }

    public var moreTitle: String { String(appLocalized: "More") }

    public var deleteGuideTitle: String {
        pendingDeletionID == publication?.id
            ? String(appLocalized: "Delete This Post?")
            : String(appLocalized: "Delete This Comment?")
    }

    public var deleteGuideMessage: String {
        if let deletionError { return deletionError.errorDescription ?? "" }
        return pendingDeletionID == publication?.id
            ? String(
                appLocalized:
                    "The post will be deleted from TabNews for everyone. This can't be undone.")
            : String(
                appLocalized:
                    "It will be deleted from TabNews for everyone. This can't be undone.")
    }
}

extension CommentNode {
    func removing(_ id: String) -> CommentNode {
        switch self {
        case .comment(let content, let replies):
            content.id == id
                ? .hidden(id: id, replies: replies)
                : .comment(content, replies: replies.map { $0.removing(id) })
        case .hidden(let hiddenID, let replies):
            .hidden(id: hiddenID, replies: replies.map { $0.removing(id) })
        }
    }
}
