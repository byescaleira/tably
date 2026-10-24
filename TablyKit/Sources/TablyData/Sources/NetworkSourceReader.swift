import Foundation
import TablyDomain

enum FeedDiscovery {
    static let commonPaths = ["feed", "rss", "feed.xml", "rss.xml", "atom.xml", "index.xml"]

    static func links(in html: String, base: URL) -> [URL] {
        html.matches(of: /<link\b[^>]*>/.ignoresCase()).compactMap { match in
            let tag = String(match.output)
            let lowered = tag.lowercased()
            guard lowered.contains("alternate"),
                lowered.contains("application/rss+xml") || lowered.contains("application/atom+xml"),
                let href = tag.firstMatch(of: /href\s*=\s*["']([^"']+)["']/.ignoresCase())
            else { return nil }
            return URL(string: HTMLEntities.decode(String(href.output.1)), relativeTo: base)?
                .absoluteURL
        }
    }

    static func candidates(for site: URL) -> [URL] {
        guard let root = URL(string: "/", relativeTo: site)?.absoluteURL else { return [] }
        return commonPaths.compactMap { URL(string: $0, relativeTo: root)?.absoluteURL }
    }
}

struct NetworkSourceReader: SourceReader {
    let session: URLSession
    let cache: CacheStore
    let now: @Sendable () -> Date

    init(
        session: URLSession = .shared, cache: CacheStore,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.session = session
        self.cache = cache
        self.now = now
    }

    func feed(of source: Source) async throws -> SourceFeed {
        do {
            var feed = try await download(source.feedURL)
            feed.fetchedAt = now()
            await save(feed, id: source.id)
            return feed
        } catch TablyError.offline {
            if let cached = await cachedFeed(of: source) { return cached }
            throw TablyError.offline
        }
    }

    func cachedFeed(of source: Source) async -> SourceFeed? {
        guard let (data, _) = await cache.list(Self.key(source.id)) else { return nil }
        return try? JSONDecoder().decode(SourceFeed.self, from: data)
    }

    func discover(_ address: URL) async throws -> (feedURL: URL, feed: SourceFeed) {
        let (data, response) = try await get(address)
        let final = response.url ?? address
        let found: (URL, SourceFeed)
        if let feed = FeedParser.parse(data, feedURL: final) {
            found = (final, feed)
        } else {
            let html = String(decoding: data, as: UTF8.self)
            let links = FeedDiscovery.links(in: html, base: final)
            let candidates = links.isEmpty ? FeedDiscovery.candidates(for: final) : links
            guard let first = try await firstFeed(in: candidates) else {
                throw TablyError.noFeedFound
            }
            found = first
        }
        var feed = found.1
        feed.fetchedAt = now()
        await save(feed, id: Source.id(of: found.0))
        return (found.0, feed)
    }

    private func firstFeed(in candidates: [URL]) async throws -> (URL, SourceFeed)? {
        let reader = self
        let feeds = await withTaskGroup(of: (Int, SourceFeed?).self) { group in
            for (index, candidate) in candidates.enumerated() {
                group.addTask { (index, try? await reader.download(candidate)) }
            }
            var found: [Int: SourceFeed] = [:]
            for await (index, feed) in group {
                if let feed { found[index] = feed }
            }
            return found
        }
        try Task.checkCancellation()
        guard let index = feeds.keys.min(), let feed = feeds[index] else { return nil }
        return (candidates[index], feed)
    }

    private func download(_ url: URL) async throws -> SourceFeed {
        let (data, response) = try await get(url)
        guard let feed = FeedParser.parse(data, feedURL: response.url ?? url) else {
            throw TablyError.unreadableFeed
        }
        return feed
    }

    private func save(_ feed: SourceFeed, id: String) async {
        guard let data = try? JSONEncoder().encode(feed) else { return }
        try? await cache.saveList(data, key: Self.key(id), kind: .source, at: now())
    }

    private func get(_ url: URL) async throws -> (Data, URLResponse) {
        var request = URLRequest(url: Self.secure(url), timeoutInterval: 20)
        request.setValue(
            "application/rss+xml, application/atom+xml, application/xml, text/xml, text/html",
            forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw TablyError.unreadableFeed
            }
            return (data, response)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError
            where [.notConnectedToInternet, .networkConnectionLost, .timedOut].contains(error.code)
        {
            throw TablyError.offline
        } catch let error as TablyError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw TablyError.unreadableFeed
        }
    }

    static func secure(_ url: URL) -> URL {
        guard url.scheme?.lowercased() == "http",
            var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
        else { return url }
        components.scheme = "https"
        return components.url ?? url
    }

    private static func key(_ id: String) -> String { "source.\(id)" }
}
