import Foundation
import Synchronization

public struct Source: Hashable, Sendable, Codable, Identifiable {
    public var title: String
    public var feedURL: URL
    public var siteURL: URL?
    public var addedAt: Date

    public init(title: String, feedURL: URL, siteURL: URL? = nil, addedAt: Date) {
        self.title = title
        self.feedURL = feedURL
        self.siteURL = siteURL
        self.addedAt = addedAt
    }

    public var id: String { Self.id(of: feedURL) }

    public static func id(of url: URL) -> String {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
            let host = components.host?.lowercased()
        else { return url.absoluteString }
        var text = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        if let port = components.port { text += ":\(port)" }
        text += components.percentEncodedPath
        if let query = components.percentEncodedQuery { text += "?" + query }
        while text.hasSuffix("/") { text.removeLast() }
        return text
    }
}

public struct SourceArticle: Hashable, Sendable, Codable, Identifiable {
    public var id: String
    public var sourceID: String
    public var sourceTitle: String
    public var title: String
    public var link: URL?
    public var author: String?
    public var publishedAt: Date?
    public var summary: String
    public var content: String?

    public init(
        id: String, sourceID: String, sourceTitle: String, title: String, link: URL? = nil,
        author: String? = nil, publishedAt: Date? = nil, summary: String = "",
        content: String? = nil
    ) {
        self.id = id
        self.sourceID = sourceID
        self.sourceTitle = sourceTitle
        self.title = title
        self.link = link
        self.author = author
        self.publishedAt = publishedAt
        self.summary = summary
        self.content = content
    }

    public var key: String { "\(sourceID)#\(id)" }
}

public struct SourceFeed: Hashable, Sendable, Codable {
    public var title: String
    public var siteURL: URL?
    public var articles: [SourceArticle]
    public var fetchedAt: Date?

    public init(
        title: String, siteURL: URL? = nil, articles: [SourceArticle], fetchedAt: Date? = nil
    ) {
        self.title = title
        self.siteURL = siteURL
        self.articles = articles
        self.fetchedAt = fetchedAt
    }
}

public protocol SourceStore: Sendable {
    func sources() async -> [Source]
    func saveSource(_ source: Source) async
    func removeSource(_ id: String) async
}

public protocol SourceReader: Sendable {
    func feed(of source: Source) async throws -> SourceFeed
    func cachedFeed(of source: Source) async -> SourceFeed?
    func discover(_ address: URL) async throws -> (feedURL: URL, feed: SourceFeed)
}

public final class MemorySourceStore: SourceStore {
    private let state = Mutex([String: Source]())

    public init(_ sources: [Source] = []) {
        state.withLock { stored in
            for source in sources { stored[source.id] = source }
        }
    }

    public func sources() async -> [Source] {
        state.withLock { $0.values.sorted { $0.addedAt < $1.addedAt } }
    }

    public func saveSource(_ source: Source) async {
        state.withLock { $0[source.id] = source }
    }

    public func removeSource(_ id: String) async {
        state.withLock { $0[id] = nil }
    }
}

public final class MemorySourceReader: SourceReader {
    private struct State {
        var feeds: [String: Result<SourceFeed, TablyError>] = [:]
        var cached: [String: SourceFeed] = [:]
        var discoveries: [String: Result<URL, TablyError>] = [:]
    }

    private let state = Mutex(State())

    public init() {}

    public func setFeed(_ result: Result<SourceFeed, TablyError>, for url: URL) {
        state.withLock { $0.feeds[Source.id(of: url)] = result }
    }

    public func setCached(_ feed: SourceFeed, for url: URL) {
        state.withLock { $0.cached[Source.id(of: url)] = feed }
    }

    public func setDiscovery(_ result: Result<URL, TablyError>, for address: URL) {
        state.withLock { $0.discoveries[Source.id(of: address)] = result }
    }

    public func feed(of source: Source) async throws -> SourceFeed {
        let result = state.withLock { $0.feeds[source.id] } ?? .failure(.onFetch)
        return try result.get()
    }

    public func cachedFeed(of source: Source) async -> SourceFeed? {
        state.withLock { $0.cached[source.id] }
    }

    public func discover(_ address: URL) async throws -> (feedURL: URL, feed: SourceFeed) {
        let key = Source.id(of: address)
        let discovered =
            state.withLock { $0.discoveries[key] } ?? .success(address)
        let url = try discovered.get()
        let feed = try state.withLock { $0.feeds[Source.id(of: url)] ?? .failure(.noFeedFound) }
            .get()
        return (url, feed)
    }
}
