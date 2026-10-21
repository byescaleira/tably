import Foundation
import TablyDomain

public struct PublicationSummary: Hashable, Sendable {
    public let title: String
    public let details: String
    private let parts: [String]
    public let domain: String?
    public let isSponsored: Bool

    public init(_ publication: Publication, now: Date) {
        title = Self.title(of: publication)
        domain = Self.domain(of: publication.sourceURL)
        isSponsored = publication.kind == .ad
        var parts = [
            String(appLocalized: "\(publication.tabcoins.balance) tabcoins"),
            String(appLocalized: "\(publication.commentCount ?? 0) comments"),
            publication.reference.username,
        ]
        if let age = Self.age(of: publication.publishedAt ?? publication.createdAt, now: now) {
            parts.append(age)
        }
        self.parts = parts
        details = parts.joined(separator: " · ")
    }

    public var accessibilityLabel: String {
        ([title, isSponsored ? String(appLocalized: "Sponsored") : nil, domain] + parts)
            .compactMap(\.self)
            .joined(separator: ", ")
    }

    public static func title(of publication: Publication) -> String {
        let title = publication.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? String(appLocalized: "Untitled") : title
    }

    public static func domain(of url: URL?) -> String? {
        guard let host = url?.host(percentEncoded: false)?.lowercased(), !host.isEmpty else {
            return nil
        }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    public static func age(of date: Date?, now: Date) -> String? {
        guard let date else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = .app
        formatter.unitsStyle = .abbreviated
        formatter.dateTimeStyle = .named
        formatter.formattingContext = .middleOfSentence
        return formatter.localizedString(for: min(date, now), relativeTo: now)
    }
}
