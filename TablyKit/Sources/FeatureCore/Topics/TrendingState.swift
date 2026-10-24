import Foundation
import Observation
import TablyDomain

public enum TrendingItem: Hashable, Sendable, Identifiable {
    case publication(Publication)
    case article(SourceArticle)

    public var id: String {
        switch self {
        case .publication(let publication): "post:" + publication.id
        case .article(let article): "article:" + article.key
        }
    }

    public var date: Date? {
        switch self {
        case .publication(let publication): publication.publishedAt
        case .article(let article): article.publishedAt
        }
    }
}

public struct TrendingSnapshot: Sendable {
    public var topics: [Topic]
    public var items: [String: TrendingItem]
    public var weights: [String: Double]
    public var matches: [String: [String]]
    public var postCount: Int
    public var articleCount: Int
    public var savedAt: Date?

    public func items(of key: String) -> [TrendingItem] {
        (matches[key] ?? []).compactMap { items[$0] }
            .sorted {
                let left = weights[$0.id] ?? 0
                let right = weights[$1.id] ?? 0
                if left != right { return left > right }
                return ($0.date ?? .distantPast) > ($1.date ?? .distantPast)
            }
    }
}

@MainActor @Observable
public final class TrendingState {
    public static let pageSize = 100

    public private(set) var snapshots: [TopicPeriod: TrendingSnapshot] = [:]
    public private(set) var failures: [TopicPeriod: TablyError] = [:]
    public private(set) var loading: Set<TopicPeriod> = []
    @ObservationIgnored private var loadedAt: [TopicPeriod: Date] = [:]
    @ObservationIgnored private let publications: any PublicationRepository
    @ObservationIgnored private let cache: any TopicCache
    @ObservationIgnored private let sources: SourceLibrary?
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        publications: any PublicationRepository, cache: any TopicCache,
        sources: SourceLibrary? = nil, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.publications = publications
        self.cache = cache
        self.sources = sources
        self.now = now
    }

    public var currentDate: Date { now() }

    public func refreshIfStale(_ period: TopicPeriod) async {
        if let date = loadedAt[period], now().timeIntervalSince(date) < period.refreshInterval {
            return
        }
        await load(period)
    }

    public func load(_ period: TopicPeriod) async {
        guard !loading.contains(period) else { return }
        loading.insert(period)
        defer { loading.remove(period) }
        if snapshots[period] == nil, let saved = await cache.publications(for: period) {
            snapshots[period] = await snapshot(saved.items, period: period, savedAt: saved.savedAt)
        }
        async let articles: Void? = sources?.refreshIfStale()
        do {
            let posts = try await collect(period)
            _ = await articles
            guard !Task.isCancelled else { return }
            await cache.save(posts, for: period)
            snapshots[period] = await snapshot(posts, period: period, savedAt: nil)
            failures[period] = nil
            loadedAt[period] = now()
        } catch is CancellationError {
            _ = await articles
        } catch {
            _ = await articles
            failures[period] = error as? TablyError ?? .onFetch
        }
    }

    public func failure(_ period: TopicPeriod) -> TablyError? {
        snapshots[period] == nil ? failures[period] : nil
    }

    private func collect(_ period: TopicPeriod) async throws -> [Publication] {
        let start = now().addingTimeInterval(-period.interval)
        var query = FeedQuery(order: .new, pageSize: Self.pageSize, isCached: false)
        var posts: [Publication] = []
        var seen: Set<String> = []
        for _ in 0..<period.pageLimit {
            let page = try await publications.feed(query)
            for post in page.items where seen.insert(post.id).inserted {
                guard let date = post.publishedAt, date >= start else { continue }
                posts.append(post)
            }
            let oldest = page.items.compactMap(\.publishedAt).min()
            guard let next = page.nextPage, let oldest, oldest >= start else { break }
            query = query.next(next)
        }
        return posts
    }

    private func snapshot(_ posts: [Publication], period: TopicPeriod, savedAt: Date?) async
        -> TrendingSnapshot
    {
        let start = now().addingTimeInterval(-period.interval)
        let articles = (sources?.articles ?? []).filter {
            ($0.publishedAt ?? .distantPast) >= start
        }
        var items: [String: TrendingItem] = [:]
        var weights: [String: Double] = [:]
        var documents: [TopicDocument] = []
        for post in posts {
            let item = TrendingItem.publication(post)
            let weight = TopicRanking.weight(
                tabcoins: post.tabcoins.balance, comments: post.commentCount ?? 0)
            items[item.id] = item
            weights[item.id] = weight
            documents.append(TopicDocument(id: item.id, text: post.title ?? "", weight: weight))
        }
        for article in articles {
            let item = TrendingItem.article(article)
            items[item.id] = item
            weights[item.id] = 1
            documents.append(
                TopicDocument(
                    id: item.id, text: article.title + ". " + article.summary, weight: 1))
        }
        let result = await Task.detached(priority: .userInitiated) {
            TopicRanking.rank(documents)
        }.value
        return TrendingSnapshot(
            topics: result.topics, items: items, weights: weights, matches: result.matches,
            postCount: posts.count, articleCount: articles.count, savedAt: savedAt)
    }
}
