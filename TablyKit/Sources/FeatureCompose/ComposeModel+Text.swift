import FeatureCore
import Foundation
import TablyDomain

extension ComposeModel {
    public var screenTitle: String {
        switch target {
        case .newPost: String(appLocalized: "New Post")
        case .reply: String(appLocalized: "Reply")
        case .edit where isTabNewsDraft: String(appLocalized: "TabNews Draft")
        case .edit where !isPost: String(appLocalized: "Edit Comment")
        case .edit: String(appLocalized: "Edit Post")
        }
    }

    public var context: String? {
        guard case .reply(_, let author) = target else { return nil }
        return String(appLocalized: "Replying to @\(author)")
    }

    public var titleFieldTitle: String { String(appLocalized: "Title") }

    public var titleError: String? {
        isTitleTooLong ? String(appLocalized: "Use up to 255 characters in the title.") : nil
    }

    public var sourceFieldTitle: String { String(appLocalized: "Source") }

    public var sourcePlaceholder: String { "https://" }

    public var sourceFooter: String {
        String(appLocalized: "Optional. Link to where the news or idea came from.")
    }

    public var sourceError: String? {
        hasInvalidSource
            ? String(appLocalized: "Use a full web address, starting with https://.") : nil
    }

    public var bodyTitle: String {
        isPost ? String(appLocalized: "Text") : String(appLocalized: "Comment")
    }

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
        isPost
            ? String(
                appLocalized:
                    "Your draft stays on this device until you publish it or save it on TabNews.")
            : String(appLocalized: "Your draft stays on this device until you send it.")
    }

    public var errorMessage: String? {
        if isBodyTooLong { return String(appLocalized: "Use up to 20,000 characters.") }
        return (problem ?? loadFailure)?.errorDescription
    }

    public var previewTitle: String { String(appLocalized: "Preview") }

    public var sendTitle: String {
        if isEditingPublished { return String(appLocalized: "Save") }
        return isPost ? String(appLocalized: "Publish") : String(appLocalized: "Send")
    }

    public var sendSymbol: String { isEditingPublished ? "checkmark" : "paperplane" }

    public var sendingLabel: String {
        if isEditingPublished { return String(appLocalized: "Saving") }
        return isPost ? String(appLocalized: "Publishing") : String(appLocalized: "Sending")
    }

    public var footerText: String {
        isEditingPublished
            ? String(appLocalized: "Your changes stay on this device until you save them.")
            : footer
    }

    public var loadFailureTitle: String {
        isPost
            ? String(appLocalized: "Couldn't load the post")
            : String(appLocalized: "Couldn't load the comment")
    }

    public var loadFailureMessage: String { loadFailure?.errorDescription ?? "" }

    public var retryTitle: String { String(appLocalized: "Try Again") }

    public var exampleTitle: String {
        isPost
            ? String(appLocalized: "How I learned Swift in 30 days")
            : String(appLocalized: "Thanks for sharing!")
    }

    public var exampleDetails: String {
        let age = now().addingTimeInterval(-7_200).formatted(
            .relative(presentation: .named).locale(.app))
        return "tabnews · \(age)"
    }

    public var savedGuideTitle: String { String(appLocalized: "Draft Saved on TabNews") }

    public var savedGuideMessage: String {
        String(appLocalized: "It waits in the Publish tab, under On TabNews, until you publish it.")
    }

    public var saveToTabNewsTitle: String {
        isTabNewsDraft
            ? String(appLocalized: "Update TabNews Draft")
            : String(appLocalized: "Save as TabNews Draft")
    }

    public var savingToTabNewsLabel: String { String(appLocalized: "Saving") }

    public var saveToTabNewsFooter: String {
        String(
            appLocalized:
                "A TabNews draft is kept in your account without being published. Tably lists the drafts saved from this app."
        )
    }

    public var discardDraftTitle: String { String(appLocalized: "Discard Draft") }

    public var discardTitle: String { String(appLocalized: "Discard This Draft?") }

    public var discardMessage: String {
        String(appLocalized: "What you wrote here will be deleted from this device.")
    }
}
