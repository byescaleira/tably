import FeatureCore
import Foundation
import TablyDomain

extension LibraryModel {
    public var title: String { String(appLocalized: "Library") }

    public var scopeTitle: String { String(appLocalized: "Show") }

    public static func title(of scope: Scope) -> String {
        switch scope {
        case .saved: String(appLocalized: "Saved")
        case .liked: String(appLocalized: "Liked")
        case .read: String(appLocalized: "Read")
        case .rated: String(appLocalized: "Rated")
        }
    }

    public static func symbol(of scope: Scope) -> String {
        switch scope {
        case .saved: "bookmark"
        case .liked: "heart"
        case .read: "book"
        case .rated: "arrowtriangle.up"
        }
    }

    public var removeTitle: String { String(appLocalized: "Remove") }

    public var clearTitle: String { String(appLocalized: "Clear History") }

    public var removeSavedTitle: String { String(appLocalized: "Remove All Saved") }

    public var removeSavedGuideTitle: String { String(appLocalized: "Remove All Saved Posts?") }

    public var removeSavedGuideMessage: String {
        String(
            appLocalized:
                "Saved posts and their downloads leave this device and your other devices. Liked and read posts stay."
        )
    }

    public var clearGuideTitle: String { String(appLocalized: "Clear Your Reading History?") }

    public var clearGuideMessage: String {
        String(
            appLocalized:
                "Posts you've read leave the Library and Continue Reading on this device. Liked posts stay."
        )
    }

    public var footer: String? {
        switch shownScope {
        case .saved:
            savedSize > 0
                ? String(
                    appLocalized:
                        "Saved posts download with their comments and images. They use \(Self.bytes(savedSize)) on this device."
                )
                : String(
                    appLocalized: "Saved posts download with their comments and images.")
        case .liked: String(appLocalized: "Liked posts stay on this device.")
        case .read: String(appLocalized: "Tably remembers the posts you open on this device.")
        case .rated: String(appLocalized: "Only ratings made in Tably appear here.")
        }
    }

    public var emptyTitle: String {
        switch shownScope {
        case .saved: String(appLocalized: "Save posts to read anywhere")
        case .liked: String(appLocalized: "Posts you like stay here")
        case .read: String(appLocalized: "Posts you read stay here")
        case .rated: String(appLocalized: "Posts you rate stay here")
        }
    }

    public var emptyMessage: String {
        switch shownScope {
        case .saved:
            String(
                appLocalized:
                    "Tap the bookmark on a post. It downloads with its comments to read without a connection."
            )
        case .liked:
            String(appLocalized: "Tap the heart on a post, or touch and hold it in the feed.")
        case .read:
            String(appLocalized: "Open a post and it shows up here, with how far you read.")
        case .rated:
            String(appLocalized: "Rate a post or comment with tabcoins and it shows up here.")
        }
    }

    public var example: PublicationSummary {
        var publication = Publication(
            id: "example", reference: PublicationReference(username: "tabnews", slug: "example"))
        publication.title = String(appLocalized: "How I learned Swift in 30 days")
        publication.tabcoins = TabcoinTotals(balance: 12, credit: 12, debit: 0)
        publication.commentCount = 4
        let date = currentDate.addingTimeInterval(-7_200)
        return PublicationSummary(
            publication, now: currentDate,
            activity: activity(at: date, direction: .up, status: .downloaded),
            progress: shownScope == .read ? 0.4 : nil)
    }

    public func summary(of item: Item) -> PublicationSummary {
        PublicationSummary(
            item.publication, now: currentDate,
            activity: activity(at: item.date, direction: item.direction, status: item.status),
            progress: item.progress)
    }

    static func bytes(_ count: Int64) -> String {
        count.formatted(.byteCount(style: .file).locale(.app))
    }

    private func activity(at date: Date, direction: VoteDirection?, status: SavedStatus?)
        -> String
    {
        let age = PublicationSummary.age(of: date, now: currentDate) ?? ""
        switch shownScope {
        case .saved:
            return switch status {
            case .downloading: String(appLocalized: "Downloading…")
            case .waiting: String(appLocalized: "Waiting for a connection")
            case .failed: String(appLocalized: "Couldn't download")
            case .downloaded, nil: String(appLocalized: "Saved \(age) · Downloaded")
            }
        case .liked: return String(appLocalized: "Liked \(age)")
        case .read: return String(appLocalized: "Read \(age)")
        case .rated:
            return direction == .down
                ? String(appLocalized: "Rated down \(age)")
                : String(appLocalized: "Rated up \(age)")
        }
    }
}
