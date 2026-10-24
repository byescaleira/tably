import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

extension ContentModel {
    public static let maximumIndent = 4
    public static let accessibleMaximumIndent = 2
    public static let placeholderComments = 3

    public static func maximumIndent(isAccessibilitySize: Bool) -> Int {
        isAccessibilitySize ? accessibleMaximumIndent : maximumIndent
    }

    public func loadComments() async {
        guard phase == .loaded, !isUnavailable else { return }
        commentsRequest += 1
        let current = commentsRequest
        if comments.isEmpty { commentsPhase = .loading }
        do {
            let loaded = try await repositories.publications.comments(of: reference)
            let bodies = Self.bodies(of: loaded)
            let parsed = await Task.detached(priority: .userInitiated) {
                bodies.mapValues { body in
                    let document = MarkdownParser.parse(body)
                    return (document, LanguageDetector.language(of: document.plainText))
                }
            }.value
            try Task.checkCancellation()
            guard current == commentsRequest else { return }
            let documents = parsed.mapValues(\.0)
            for (id, document) in commentDocuments where documents[id] != document {
                forgetTranslation(of: .comment(id))
            }
            comments = loaded
            commentDocuments = documents
            commentPublications = Self.publications(of: loaded)
            for (id, entry) in parsed { languages[.comment(id)] = entry.1 }
            commentsPhase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == commentsRequest, comments.isEmpty else { return }
            commentsPhase = .failed(error as? TablyError ?? .onFetch)
        }
    }

    public func toggle(_ id: String) {
        if collapsed.contains(id) { collapsed.remove(id) } else { collapsed.insert(id) }
    }

    public func commentRows(maximumIndent: Int) -> [CommentRow] {
        var rows: [CommentRow] = []
        for node in comments {
            append(node, depth: 0, parent: nil, maximumIndent: maximumIndent, to: &rows)
        }
        return rows
    }

    public func document(of row: CommentRow) -> MarkdownDocument? {
        row.isBlocked ? nil : commentDocuments[row.id]
    }

    public var commentCount: Int {
        comments.reduce(0) { $0 + $1.visibleCount }
    }

    public var commentsTitle: String { String(appLocalized: "Comments") }

    public var hasNoComments: Bool { commentsPhase == .loaded && comments.isEmpty }

    public var emptyCommentsText: String { String(appLocalized: "No comments yet") }

    public var emptyCommentsMessage: String {
        String(appLocalized: "Be the first to share what you think.")
    }

    public var commentsFooter: String? {
        guard commentsPhase == .loaded, !comments.isEmpty else { return nil }
        #if os(macOS)
            return hasTranslatableComment
                ? String(
                    appLocalized:
                        "Click an author to collapse or expand the conversation. Control-click to reply, see the profile or translate."
                )
                : String(
                    appLocalized:
                        "Click an author to collapse or expand the conversation. Control-click to reply or see the profile."
                )
        #elseif os(tvOS)
            return String(
                appLocalized:
                    "Tap an author to collapse or expand the conversation. Touch and hold to see the profile."
            )
        #else
            return hasTranslatableComment
                ? String(
                    appLocalized:
                        "Tap an author to collapse or expand the conversation. Touch and hold to reply, see the profile or translate."
                )
                : String(
                    appLocalized:
                        "Tap an author to collapse or expand the conversation. Touch and hold to reply or see the profile."
                )
        #endif
    }

    public var hasTranslatableComment: Bool {
        commentDocuments.keys.contains { canTranslate(.comment($0)) }
    }

    public var placeholderComment: (author: String, details: String, body: String) {
        (
            "tabnews", String(appLocalized: "\(3) tabcoins"),
            String(repeating: "Tably ", count: 18)
        )
    }

    public var commentsFailure: TablyError? {
        if case .failed(let error) = commentsPhase { error } else { nil }
    }

    public var commentsFailureDescription: String {
        commentsFailure?.errorDescription ?? ""
    }

    public var discussionErrorText: String? { discussionError?.errorDescription }

    public var isLoadingComments: Bool { commentsPhase == .loading }

    private func append(
        _ node: CommentNode, depth: Int, parent: String?, maximumIndent: Int,
        to rows: inout [CommentRow]
    ) {
        let isCollapsed = collapsed.contains(node.id)
        let hidden = isCollapsed ? node.replies.reduce(0) { $0 + $1.visibleCount } : 0
        let username = node.content?.reference.username
        let isBlocked = username.map { library?.isBlocked($0) == true } ?? false
        let author = isBlocked ? nil : username
        rows.append(
            CommentRow(
                id: node.id, depth: min(depth, maximumIndent), author: author,
                details: isBlocked ? nil : details(of: node.content),
                replyingTo: depth > maximumIndent ? parent : nil, isCollapsed: isCollapsed,
                hiddenReplies: hidden, isBlocked: isBlocked))
        guard !isCollapsed else { return }
        for reply in node.replies {
            append(
                reply, depth: depth + 1, parent: author, maximumIndent: maximumIndent, to: &rows)
        }
    }

    private func details(of comment: Publication?) -> String? {
        guard let comment else { return nil }
        let age = PublicationSummary.age(
            of: comment.publishedAt ?? comment.createdAt, now: currentDate)
        guard !Self.showsVoteControls else { return age }
        return [age, String(appLocalized: "\(comment.tabcoins.balance) tabcoins")]
            .compactMap(\.self)
            .joined(separator: " · ")
    }

    private static func publications(of nodes: [CommentNode]) -> [String: Publication] {
        var publications: [String: Publication] = [:]
        var pending = nodes
        while let node = pending.popLast() {
            if let content = node.content { publications[node.id] = content }
            pending.append(contentsOf: node.replies)
        }
        return publications
    }

    private static func bodies(of nodes: [CommentNode]) -> [String: String] {
        var bodies: [String: String] = [:]
        var pending = nodes
        while let node = pending.popLast() {
            if let body = node.content?.body { bodies[node.id] = body }
            pending.append(contentsOf: node.replies)
        }
        return bodies
    }
}
