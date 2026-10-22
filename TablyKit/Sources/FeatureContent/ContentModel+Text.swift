import FeatureCore
import Foundation
import TablyDomain

extension ContentModel {
    public var title: String {
        guard let publication else { return "" }
        return publication.isComment
            ? String(appLocalized: "Comment by \(reference.username)")
            : PublicationSummary.title(of: publication)
    }

    public var author: String { reference.username }

    public var bylineAuthor: String? { isComment ? nil : author }

    public var headerTitle: String { isLoading ? exampleTitle : displayedTitle }

    public static let placeholderLines = (1...6).map { String(repeating: "Tably ", count: 10 + $0) }

    public var dateText: String? {
        dateParts.isEmpty ? nil : dateParts.joined(separator: " · ")
    }

    private var dateParts: [String] {
        guard let date = publication?.publishedAt ?? publication?.createdAt else { return [] }
        let absolute = date.formatted(
            Date.FormatStyle(date: .abbreviated, time: .omitted, locale: .app))
        return [absolute, PublicationSummary.age(of: date, now: currentDate)].compactMap(\.self)
    }

    public var editedText: String? {
        isEdited ? String(appLocalized: "Edited") : nil
    }

    public var statsText: String { statsParts.joined(separator: " · ") }

    private var statsParts: [String] {
        let comments = String(appLocalized: "\(publication?.commentCount ?? 0) comments")
        guard !Self.showsVoteControls else { return [comments] }
        return [String(appLocalized: "\(publication?.tabcoins.balance ?? 0) tabcoins"), comments]
    }

    public var sourceURL: URL? { publication?.sourceURL }

    public var sourceDomain: String? { PublicationSummary.domain(of: sourceURL) }

    public var hasBody: Bool { !(document?.blocks.isEmpty ?? true) }

    public var showsEmptyState: Bool { isUnavailable || failure != nil }

    public var emptyStateTitle: String {
        isUnavailable
            ? String(appLocalized: "This post isn't available")
            : String(appLocalized: "Couldn't load the post")
    }

    public var emptyStateDescription: String {
        isUnavailable
            ? String(appLocalized: "It was deleted or isn't public on TabNews anymore.")
            : failure?.errorDescription ?? ""
    }

    public enum EmptyStateAction: Equatable, Sendable {
        case retry, back
    }

    public var emptyStateAction: EmptyStateAction? {
        guard showsEmptyState else { return nil }
        return failure == nil ? .back : .retry
    }

    public var emptyStateActionTitle: String? {
        switch emptyStateAction {
        case .retry: String(appLocalized: "Try Again")
        case .back: String(appLocalized: "Back")
        case nil: nil
        }
    }

    public var sourceText: String? {
        sourceDomain.map { String(appLocalized: "Source: \($0)") }
    }

    public var exampleTitle: String { String(appLocalized: "How I learned Swift in 30 days") }

    public var exampleDetails: String {
        [
            "tabnews",
            PublicationSummary.age(of: currentDate.addingTimeInterval(-7_200), now: currentDate),
        ]
        .compactMap(\.self)
        .joined(separator: " · ")
    }

    public var accessibilityDetails: String {
        (dateParts + [editedText].compactMap(\.self) + statsParts).joined(separator: ", ")
    }

    public var authorProfileTitle: String {
        String(appLocalized: "View Profile of \(author)")
    }
}
