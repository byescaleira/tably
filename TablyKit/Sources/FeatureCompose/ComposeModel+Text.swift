import FeatureCore
import Foundation
import TablyDomain

extension ComposeModel {
    public var title: String {
        switch target {
        case .newPost: String(appLocalized: "New Post")
        case .reply: String(appLocalized: "Reply")
        case .edit: String(appLocalized: "Edit")
        }
    }

    public var context: String? {
        guard case .reply(_, let author) = target else { return nil }
        return String(appLocalized: "Replying to @\(author)")
    }

    public var bodyTitle: String { String(appLocalized: "Comment") }

    public var bodyPlaceholder: String { String(appLocalized: "Write in Markdown") }

    public var bodyHint: String { context ?? "" }

    public var counter: String? {
        guard body.count >= Self.counterThreshold else { return nil }
        let limit = PublicationDraft.bodyLimit
        return
            "\(body.count.formatted(.number.locale(.app)))/\(limit.formatted(.number.locale(.app)))"
    }

    public var counterLabel: String {
        String(appLocalized: "Characters used: \(body.count) of \(PublicationDraft.bodyLimit)")
    }

    public var footer: String {
        String(appLocalized: "Your draft stays on this device until you send it.")
    }

    public var errorMessage: String? {
        if isBodyTooLong { return String(appLocalized: "Use up to 20,000 characters.") }
        return problem?.errorDescription
    }

    public var previewTitle: String { String(appLocalized: "Preview") }

    public var sendTitle: String { String(appLocalized: "Send") }

    public var sendingLabel: String { String(appLocalized: "Sending") }

    public var discardDraftTitle: String { String(appLocalized: "Discard Draft") }

    public var discardTitle: String { String(appLocalized: "Discard This Draft?") }

    public var discardMessage: String {
        String(appLocalized: "What you wrote here will be deleted from this device.")
    }
}
