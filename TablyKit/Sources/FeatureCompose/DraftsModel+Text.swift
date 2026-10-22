import FeatureCore
import Foundation
import TablyDomain

extension DraftsModel {
    public var screenTitle: String { String(appLocalized: "TabNews Drafts") }

    public func displayTitle(of draft: SentDraft) -> String {
        draft.title.isEmpty ? String(appLocalized: "Untitled") : draft.title
    }

    public func details(of draft: SentDraft) -> String {
        savedText(draft.savedAt)
    }

    public var footer: String {
        String(
            appLocalized:
                "Drafts you save on TabNews from Tably show up here. Drafts saved on the website don't, because TabNews doesn't share them."
        )
    }

    public var emptyTitle: String { String(appLocalized: "No TabNews Drafts") }

    public var emptyMessage: String {
        String(
            appLocalized:
                "Drafts you save on TabNews from Tably wait here until you publish them. Drafts saved on the website don't show up."
        )
    }

    public var newPostTitle: String { String(appLocalized: "New Post") }

    public var exampleTitle: String { String(appLocalized: "How I learned Swift in 30 days") }

    public var exampleDetails: String { savedText(now().addingTimeInterval(-7_200)) }

    public var deleteTitle: String { String(appLocalized: "Delete Draft") }

    public var deletingLabel: String { String(appLocalized: "Deleting") }

    public var deleteGuideTitle: String { String(appLocalized: "Delete This Draft from TabNews?") }

    public var deleteGuideMessage: String {
        String(appLocalized: "The draft will be deleted from your TabNews account.")
    }

    public var errorMessage: String? { problem?.errorDescription }

    private func savedText(_ date: Date) -> String {
        let age = date.formatted(.relative(presentation: .named).locale(.app))
        return String(appLocalized: "Saved \(age)")
    }
}
