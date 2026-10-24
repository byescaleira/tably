import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class ArticleModel {
    public let article: SourceArticle
    public let document: MarkdownDocument?
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(article: SourceArticle, now: @escaping @Sendable () -> Date = { .now }) {
        self.article = article
        self.now = now
        let parsed = article.content.map(MarkdownParser.parse)
        document = parsed?.blocks.isEmpty == false ? parsed : nil
    }

    public var title: String { article.title }
    public var sourceTitle: String { article.sourceTitle }
    public var hasContent: Bool { document != nil }
    public var summary: String { article.summary }
    public var link: URL? {
        guard let link = article.link, ["http", "https"].contains(link.scheme?.lowercased())
        else { return nil }
        return link
    }

    public var byline: String {
        let date = article.publishedAt.map {
            $0.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: .app))
        }
        let age = PublicationSummary.age(of: article.publishedAt, now: now())
        return [article.author, date, age].compactMap(\.self).joined(separator: " · ")
    }

    public var openTitle: String { String(appLocalized: "Open Website") }

    public var summaryNote: String {
        String(
            appLocalized: "This source shares only a summary. The full article is on the website.")
    }

    public var linkText: String? { link?.host() }
}

@MainActor @Observable
public final class ManageSourcesModel {
    public let library: SourceLibrary
    public var isAdding = false
    @ObservationIgnored private let isPro: @MainActor () -> Bool

    public init(library: SourceLibrary, isPro: @escaping @MainActor () -> Bool) {
        self.library = library
        self.isPro = isPro
    }

    public var sources: [Source] { library.sources }
    public var isProOn: Bool { isPro() }
    public var canAdd: Bool { library.canAdd(isPro: isPro()) }

    public func start() async {
        await library.load()
    }

    public func remove(_ source: Source) async {
        await library.remove(source)
    }

    public func detail(of source: Source) -> String {
        let host = (source.siteURL ?? source.feedURL).host() ?? source.feedURL.absoluteString
        let count = library.articleCount(of: source)
        if library.failures[source.id] != nil {
            return "\(host) · " + String(appLocalized: "Couldn't update")
        }
        return "\(host) · " + String(appLocalized: "\(count) articles")
    }

    public var title: String { String(appLocalized: "Manage Sources") }
    public var addTitle: String { String(appLocalized: "Add Source") }
    public var removeTitle: String { String(appLocalized: "Remove") }
    public var emptyTitle: String { String(appLocalized: "No sources yet") }

    public var footer: String {
        canAdd ? String(appLocalized: "Sources sit beside TabNews in the Feed tab.") : limitText
    }

    public var addHint: String { canAdd ? "" : limitText }

    public var limitText: String {
        String(
            appLocalized:
                "Free includes \(SourceLibrary.freeLimit) sources. Tably Pro has no limit.")
    }
}
