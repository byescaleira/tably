import Foundation

public enum ComposeTarget: Hashable, Sendable {
    case newPost
    case reply(parentID: String, author: String)
    case edit(PublicationReference)

    public var draftKey: String {
        switch self {
        case .newPost: "post"
        case .reply(let parentID, _): "reply-\(parentID)"
        case .edit(let reference): "edit-\(reference.username)-\(reference.slug)"
        }
    }

    public var parentID: String? {
        if case .reply(let parentID, _) = self { parentID } else { nil }
    }
}
