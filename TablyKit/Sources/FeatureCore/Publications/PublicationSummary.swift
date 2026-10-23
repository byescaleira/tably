import Foundation
import TablyDomain
import TablyMarkdown

public struct PublicationSummary: Hashable, Sendable {
    public let title: String
    public let details: String
    private let parts: [String]
    public let domain: String?
    public let isSponsored: Bool
    public let author: String
    public let showsAuthor: Bool
    public let age: String?
    public let tabcoins: Int
    public let comments: Int

    public init(_ publication: Publication, now: Date, showsAuthor: Bool = true) {
        title = Self.title(of: publication)
        domain = Self.domain(of: publication.sourceURL)
        isSponsored = publication.kind == .ad
        author = publication.reference.username
        self.showsAuthor = showsAuthor
        age = Self.age(of: publication.publishedAt ?? publication.createdAt, now: now)
        tabcoins = publication.tabcoins.balance
        comments = publication.commentCount ?? 0
        var parts = [
            String(appLocalized: "\(publication.tabcoins.balance) tabcoins"),
            String(appLocalized: "\(publication.commentCount ?? 0) comments"),
        ]
        if showsAuthor { parts.append(publication.reference.username) }
        if let age { parts.append(age) }
        self.parts = parts
        details = parts.joined(separator: " · ")
    }

    public var tabcoinsText: String { tabcoins.formatted(.number.locale(.app)) }

    public var commentsText: String { comments.formatted(.number.locale(.app)) }

    public var byline: String {
        [showsAuthor ? author : nil, age].compactMap(\.self).joined(separator: " · ")
    }

    public var authorSymbol: String {
        InitialSymbol.of(author, fallback: "person.crop.circle.fill")
    }

    public var authorProfileTitle: String {
        String(appLocalized: "View Profile of \(author)")
    }

    public var accessibilityLabel: String {
        ([title, isSponsored ? String(appLocalized: "Sponsored") : nil, domain] + parts)
            .compactMap(\.self)
            .joined(separator: ", ")
    }

    public static let excerptLength = 140

    public static func title(of publication: Publication) -> String {
        let title = publication.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? String(appLocalized: "Untitled") : title
    }

    public static func excerpt(of markdown: String) -> String? {
        let text = MarkdownParser.parse(markdown).plainText
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        guard !text.isEmpty else { return nil }
        return text.count > excerptLength ? String(text.prefix(excerptLength)) + "…" : text
    }

    public static func titled(_ publication: Publication) -> Publication {
        guard publication.isComment, publication.title?.isEmpty ?? true,
            let excerpt = publication.body.flatMap(excerpt(of:))
        else { return publication }
        var titled = publication
        titled.title = excerpt
        return titled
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
