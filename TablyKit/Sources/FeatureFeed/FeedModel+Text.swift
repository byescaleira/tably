import FeatureCore
import Foundation
import TablyDomain

extension FeedModel {
    public static func title(of order: FeedQuery.Order) -> String {
        switch order {
        case .relevant: String(appLocalized: "Relevant")
        case .new: String(appLocalized: "Recent")
        case .old: String(appLocalized: "Oldest")
        }
    }

    public static func symbol(of order: FeedQuery.Order) -> String {
        switch order {
        case .relevant: "flame"
        case .new: "clock"
        case .old: "clock.arrow.circlepath"
        }
    }

    public var mutedText: String? {
        mutedCount > 0 ? String(appLocalized: "\(mutedCount) posts hidden by your filters") : nil
    }

    public func summary(of publication: Publication) -> PublicationSummary {
        PublicationSummary(publication, now: currentDate)
    }

    public var offlineText: String? {
        guard case .cache(let date) = source else { return nil }
        let age = PublicationSummary.age(of: date, now: currentDate) ?? ""
        return String(appLocalized: "Offline · updated \(age)")
    }

    public var failureTitle: String {
        failure == .offline
            ? String(appLocalized: "No connection") : String(appLocalized: "Couldn't load TabNews")
    }

    public var failureDescription: String {
        failure?.errorDescription ?? ""
    }

    public var footerErrorDescription: String {
        footerError?.errorDescription ?? ""
    }

    public var showsEmptyState: Bool { failure != nil || isEmpty }

    public var emptyStateTitle: String { failure == nil ? emptyTitle : failureTitle }

    public var emptyStateDescription: String {
        failure == nil ? emptyDescription : failureDescription
    }

    public var emptyStateActionTitle: String {
        offersRecent ? String(appLocalized: "See Recent") : String(appLocalized: "Try Again")
    }

    public func emptyStateAction() async {
        if offersRecent { showRecent() } else { await load() }
    }

    private var offersRecent: Bool { failure == nil && order == .relevant }

    public var emptyTitle: String {
        String(appLocalized: "No posts here yet")
    }

    public var emptyDescription: String {
        order == .relevant
            ? String(
                appLocalized: "No post earned tabcoins in the last days. Recent shows everything.")
            : String(appLocalized: "TabNews has no recent posts right now.")
    }

    public static let placeholders: [Publication] = [36, 58, 24, 70, 44, 30].enumerated().map {
        index, length in
        var publication = Publication(
            id: "placeholder-\(index)",
            reference: PublicationReference(username: "tabnews", slug: "placeholder-\(index)"))
        publication.title = String(repeating: "Tably ", count: length / 6)
        return publication
    }

    public var examples: [PublicationSummary] {
        let now = currentDate
        var swift = Publication(
            id: "example-swift",
            reference: PublicationReference(username: "tabnews", slug: "example-swift"))
        swift.title = String(appLocalized: "How I learned Swift in 30 days")
        swift.sourceURL = URL(string: "https://github.com")
        swift.tabcoins = TabcoinTotals(balance: 12)
        swift.commentCount = 4
        swift.publishedAt = now.addingTimeInterval(-2 * 3_600)
        var week = Publication(
            id: "example-week",
            reference: PublicationReference(username: "filipe", slug: "example-week"))
        week.title = String(appLocalized: "What happened in tech this week")
        week.tabcoins = TabcoinTotals(balance: 8)
        week.commentCount = 3
        week.publishedAt = now.addingTimeInterval(-5 * 3_600)
        return [swift, week].map { PublicationSummary($0, now: now) }
    }
}
