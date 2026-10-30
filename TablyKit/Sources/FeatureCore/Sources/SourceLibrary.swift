import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SourceLibrary {
    nonisolated public static let freeLimit = 3
    public static let staleInterval: TimeInterval = 900
    public static let articleLimit = 200

    public private(set) var sources: [Source] = [] {
        didSet { articles = Self.merge(sources: sources, feeds: feeds) }
    }
    public private(set) var feeds: [String: SourceFeed] = [:] {
        didSet { articles = Self.merge(sources: sources, feeds: feeds) }
    }
    public private(set) var articles: [SourceArticle] = []
    public private(set) var failures: [String: TablyError] = [:]
    public private(set) var isLoaded = false
    public private(set) var isRefreshing = false
    @ObservationIgnored private var refreshedAt: Date?
    @ObservationIgnored private let store: any SourceStore
    @ObservationIgnored private let reader: any SourceReader
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        store: any SourceStore, reader: any SourceReader,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.store = store
        self.reader = reader
        self.now = now
    }

    public var currentDate: Date { now() }

    static func merge(sources: [Source], feeds: [String: SourceFeed]) -> [SourceArticle] {
        var seen: Set<String> = []
        let all = sources.flatMap { feeds[$0.id]?.articles ?? [] }
            .filter { article in
                let link = article.link.map { "link:" + Source.id(of: $0) }
                guard seen.insert(article.key).inserted else { return false }
                guard let link else { return true }
                return seen.insert(link).inserted
            }
        return Array(
            all.sorted { ($0.publishedAt ?? .distantPast) > ($1.publishedAt ?? .distantPast) }
                .prefix(articleLimit))
    }

    public func latest(_ count: Int) -> [SourceArticle] {
        Array(articles.prefix(count))
    }

    public func articleCount(of source: Source) -> Int {
        feeds[source.id]?.articles.count ?? 0
    }

    public var isEmpty: Bool { isLoaded && sources.isEmpty }

    public var failure: TablyError? {
        guard !sources.isEmpty, articles.isEmpty,
            sources.allSatisfy({ failures[$0.id] != nil })
        else { return nil }
        return failures[sources[0].id]
    }

    public func canAdd(isPro: Bool) -> Bool {
        isPro || sources.count < Self.freeLimit
    }

    public func contains(_ url: URL) -> Bool {
        let id = Source.id(of: url)
        return sources.contains { $0.id == id || ($0.siteURL.map(Source.id(of:)) == id) }
    }

    public func load() async {
        guard !isLoaded else { return }
        sources = await store.sources()
        for source in sources where feeds[source.id] == nil {
            if let cached = await reader.cachedFeed(of: source) { feeds[source.id] = cached }
        }
        isLoaded = true
    }

    public func refreshIfStale() async {
        await load()
        if let refreshedAt, now().timeIntervalSince(refreshedAt) < Self.staleInterval { return }
        await refresh()
    }

    public func refresh() async {
        await load()
        guard !isRefreshing, !sources.isEmpty else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        let reader = reader
        let results = await withTaskGroup(of: (String, Result<SourceFeed, TablyError>?).self) {
            group in
            for source in sources {
                group.addTask {
                    do {
                        return (source.id, .success(try await reader.feed(of: source)))
                    } catch is CancellationError {
                        return (source.id, nil)
                    } catch let error as TablyError {
                        return (source.id, .failure(error))
                    } catch {
                        return (source.id, .failure(.unreadableFeed))
                    }
                }
            }
            var collected: [(String, Result<SourceFeed, TablyError>?)] = []
            for await result in group { collected.append(result) }
            return collected
        }
        guard !Task.isCancelled else { return }
        let current = Set(sources.map(\.id))
        var isComplete = true
        for (id, result) in results where current.contains(id) {
            switch result {
            case .success(let feed):
                feeds[id] = feed
                failures[id] = nil
            case .failure(let error):
                failures[id] = error
            case nil:
                isComplete = false
            }
        }
        if isComplete { refreshedAt = now() }
    }

    @discardableResult
    public func add(_ url: URL) async throws -> Source {
        await load()
        guard !contains(url) else { throw TablyError.sourceExists }
        let (feedURL, feed) = try await reader.discover(url)
        guard !contains(feedURL) else { throw TablyError.sourceExists }
        let source = Source(
            title: feed.title, feedURL: feedURL, siteURL: feed.siteURL, addedAt: now())
        sources.append(source)
        var stored = feed
        stored.fetchedAt = now()
        feeds[source.id] = stored
        failures[source.id] = nil
        await store.saveSource(source)
        return source
    }

    public func remove(_ source: Source) async {
        sources.removeAll { $0.id == source.id }
        feeds[source.id] = nil
        failures[source.id] = nil
        await store.removeSource(source.id)
    }

    public static func url(from address: String) -> URL? {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(" ") else { return nil }
        if !text.lowercased().hasPrefix("http://"), !text.lowercased().hasPrefix("https://") {
            text = "https://" + text
        }
        guard let url = URL(string: text), let host = url.host(), host.contains(".") else {
            return nil
        }
        return url
    }
}
