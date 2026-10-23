import FeatureCore
import Foundation
import TablyDomain

extension PublishModel {
    public var title: String { String(appLocalized: "Publish") }

    public var newPostTitle: String { String(appLocalized: "New Post") }

    public var heroTitle: String { String(appLocalized: "Write for TabNews") }

    public var heroMessage: String {
        isSignedIn
            ? String(appLocalized: "A title, Markdown text and, if you like, a source link.")
            : String(appLocalized: "Sign in to publish. Drafts save themselves on this device.")
    }

    public var deviceTitle: String { String(appLocalized: "On This Device") }

    public var deviceFooter: String {
        String(appLocalized: "Drafts save themselves while you write and leave when you send.")
    }

    public var tabNewsTitle: String { String(appLocalized: "On TabNews") }

    public var tipsFooter: String {
        String(
            appLocalized:
                "TabNews posts use Markdown. Titles go up to \(PublicationDraft.titleLimit) characters."
        )
    }

    public var discardTitle: String { String(appLocalized: "Discard Draft") }

    public var discardGuideTitle: String { String(appLocalized: "Discard This Draft?") }

    public var discardGuideMessage: String {
        String(appLocalized: "What you wrote here will be deleted from this device.")
    }

    public func displayTitle(of draft: LocalDraft) -> String {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty { return title }
        return PublicationSummary.excerpt(of: draft.body) ?? String(appLocalized: "Untitled")
    }

    public func details(of draft: LocalDraft) -> String {
        let age = draft.updatedAt.formatted(.relative(presentation: .named).locale(.app))
        return [kind(of: draft), String(appLocalized: "Saved \(age)")].joined(separator: " · ")
    }

    private func kind(of draft: LocalDraft) -> String {
        switch target(of: draft) {
        case .newPost: String(appLocalized: "Post")
        case .reply(_, let author): String(appLocalized: "Reply to \(author)")
        case .edit(_, let isComment):
            isComment ? String(appLocalized: "Comment Edit") : String(appLocalized: "Post Edit")
        }
    }
}
