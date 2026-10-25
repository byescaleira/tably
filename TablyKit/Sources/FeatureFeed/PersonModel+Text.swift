import FeatureCore
import Foundation
import TablyDomain

extension PersonModel {
    public static func title(of scope: FeedQuery.Scope) -> String {
        switch scope {
        case .posts: String(appLocalized: "Posts")
        case .comments: String(appLocalized: "Comments")
        case .everything: String(appLocalized: "Everything")
        }
    }

    public static func symbol(of scope: FeedQuery.Scope) -> String {
        switch scope {
        case .posts: "doc.text"
        case .comments: "bubble.left"
        case .everything: "square.stack"
        }
    }

    public var scopeTitle: String { String(appLocalized: "Show") }

    public var authorSymbol: String {
        InitialSymbol.of(username, fallback: "person.crop.circle.fill")
    }

    public var memberSinceText: String? {
        guard let since = isLoading ? currentDate : person?.createdAt else { return nil }
        let year = since.formatted(Date.FormatStyle(locale: .app).year())
        return String(appLocalized: "Member since \(year)")
    }

    public var tabcoins: Int? { isLoading ? 0 : person?.tabcoins }

    public var tabcoinsText: String? {
        tabcoins.map { String(appLocalized: "\($0) tabcoins") }
    }

    public var tabcashText: String? {
        (isLoading ? 0 : person?.tabcash).map { String(appLocalized: "\($0) tabcash") }
    }

    public var balanceFooter: String? {
        guard isOwnProfile, !isLoading else { return nil }
        return String(
            appLocalized:
                "Tabcoins come from the ratings your content receives. Rating someone else's content costs 2 tabcoins and earns 1 tabcash."
        )
    }

    public var showsHero: Bool {
        memberSinceText != nil || tabcoinsText != nil || tabcashText != nil
    }

    public var hasBio: Bool { !(bio?.blocks.isEmpty ?? true) }

    public var accessibilityHeader: String {
        isLoading
            ? String(appLocalized: "Loading profile")
            : [tabcoinsText, tabcashText, memberSinceText]
                .compactMap(\.self)
                .joined(separator: ", ")
    }

    public func summary(of publication: Publication) -> PublicationSummary {
        PublicationSummary(publication, now: currentDate, showsAuthor: false)
    }

    public var loadingListLabel: String {
        scope == .comments
            ? String(appLocalized: "Loading comments") : String(appLocalized: "Loading posts")
    }

    public var showsEmptyList: Bool {
        listPhase == .loaded && shownPublications.isEmpty && nextPage == nil
    }

    public var emptyListText: String {
        scope == .comments
            ? String(appLocalized: "No comments yet") : String(appLocalized: "No posts yet")
    }

    public var emptyListAnimation: TablyAnimation { scope == .comments ? .conversation : .posts }

    public var listFailure: TablyError? {
        if case .failed(let error) = listPhase { error } else { nil }
    }

    public var listFailureDescription: String { listFailure?.errorDescription ?? "" }

    public var footerErrorDescription: String { footerError?.errorDescription ?? "" }

    public var showsEmptyState: Bool { emptyStateAction != nil }

    public var emptyStateTitle: String {
        isUnavailable
            ? String(appLocalized: "Profile not found")
            : String(appLocalized: "Couldn't load the profile")
    }

    public var emptyStateDescription: String {
        isUnavailable
            ? String(appLocalized: "This profile doesn't exist or isn't on TabNews anymore.")
            : failure?.errorDescription ?? ""
    }

    public var emptyStateActionTitle: String? {
        switch emptyStateAction {
        case .retry: String(appLocalized: "Try Again")
        case .back: String(appLocalized: "Back")
        case nil: nil
        }
    }

    public var exampleName: String { "tabnews" }

    public var exampleDetails: String {
        let month = currentDate.formatted(Date.FormatStyle(locale: .app).month(.wide).year())
        return String(appLocalized: "Member since \(month)")
    }
}
