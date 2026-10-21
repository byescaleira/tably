import Foundation

public enum CommentNode: Identifiable, Hashable, Sendable, Codable {
    case comment(Publication, replies: [CommentNode])
    case hidden(id: String, replies: [CommentNode])

    public var id: String {
        switch self {
        case .comment(let content, _): content.id
        case .hidden(let id, _): id
        }
    }

    public var content: Publication? {
        if case .comment(let content, _) = self { content } else { nil }
    }

    public var replies: [CommentNode] {
        switch self {
        case .comment(_, let replies), .hidden(_, let replies): replies
        }
    }

    public var visibleCount: Int {
        (content == nil ? 0 : 1) + replies.reduce(0) { $0 + $1.visibleCount }
    }
}
