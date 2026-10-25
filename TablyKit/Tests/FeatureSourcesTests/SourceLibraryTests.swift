import FeatureCore
import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import FeatureSources

@MainActor
struct SourceLibraryTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func url(_ text: String) throws -> URL {
        try #require(URL(string: text))
    }

    private func feed(_ title: String, _ feedURL: URL, dates: [TimeInterval]) -> SourceFeed {
        SourceFeed(
            title: title,
            articles: dates.enumerated().map { index, offset in
                SourceArticle(
                    id: "\(title)-\(index)", sourceID: Source.id(of: feedURL), sourceTitle: title,
                    title: "\(title) \(index)", publishedAt: now.addingTimeInterval(offset))
            })
    }

    @Test func addsASourceFoundFromItsSiteAndMergesArticlesByDate() async throws {
        let reader = MemorySourceReader()
        let blog = try url("https://blog.example.com/feed")
        let news = try url("https://news.example.com/rss")
        reader.setDiscovery(.success(blog), for: try url("https://blog.example.com"))
        reader.setFeed(.success(feed("Blog", blog, dates: [-100, -300])), for: blog)
        reader.setFeed(.success(feed("News", news, dates: [-200])), for: news)
        let library = SourceLibrary(store: MemorySourceStore(), reader: reader) { [now] in now }
        let source = try await library.add(try url("https://blog.example.com"))
        #expect(source.feedURL == blog)
        #expect(source.title == "Blog")
        try await library.add(news)
        #expect(library.articles.map(\.title) == ["Blog 0", "News 0", "Blog 1"])
        #expect(library.latest(1).map(\.title) == ["Blog 0"])
    }

    @Test func refusesDuplicatesAndAddressesWithoutAFeed() async throws {
        let reader = MemorySourceReader()
        let blog = try url("https://blog.example.com/feed")
        reader.setFeed(.success(feed("Blog", blog, dates: [0])), for: blog)
        let library = SourceLibrary(store: MemorySourceStore(), reader: reader) { [now] in now }
        try await library.add(blog)
        await #expect(throws: TablyError.sourceExists) {
            try await library.add(try url("http://www.blog.example.com/feed/"))
        }
        await #expect(throws: TablyError.noFeedFound) {
            try await library.add(try url("https://empty.example.com"))
        }
    }

    @Test func freeHasALimitAndProDoesNot() async throws {
        let reader = MemorySourceReader()
        let library = SourceLibrary(store: MemorySourceStore(), reader: reader) { [now] in now }
        for index in 0..<SourceLibrary.freeLimit {
            let address = try url("https://s\(index).example.com/feed")
            reader.setFeed(.success(feed("S\(index)", address, dates: [0])), for: address)
            try await library.add(address)
        }
        #expect(!library.canAdd(isPro: false))
        #expect(library.canAdd(isPro: true))
    }

    @Test func refreshKeepsTheCacheWhenOfflineAndRemovingForgetsTheSource() async throws {
        let reader = MemorySourceReader()
        let blog = try url("https://blog.example.com/feed")
        let source = Source(title: "Blog", feedURL: blog, addedAt: now)
        reader.setCached(feed("Blog", blog, dates: [0]), for: blog)
        reader.setFeed(.failure(.offline), for: blog)
        let library = SourceLibrary(store: MemorySourceStore([source]), reader: reader) {
            [now] in now
        }
        await library.refresh()
        #expect(library.articles.count == 1)
        #expect(library.failure == nil)
        await library.remove(source)
        #expect(library.articles.isEmpty)
        #expect(library.isEmpty)
    }

    @Test func everySourceFailingWithoutArticlesIsAFailure() async throws {
        let reader = MemorySourceReader()
        let blog = try url("https://blog.example.com/feed")
        reader.setFeed(.failure(.offline), for: blog)
        let library = SourceLibrary(
            store: MemorySourceStore([Source(title: "Blog", feedURL: blog, addedAt: now)]),
            reader: reader
        ) { [now] in now }
        await library.refresh()
        #expect(library.failure == .offline)
    }

    @Test func addressesBecomeURLs() {
        #expect(
            SourceLibrary.url(from: " tecnoblog.net ")?.absoluteString == "https://tecnoblog.net")
        #expect(SourceLibrary.url(from: "not a site") == nil)
        #expect(SourceLibrary.url(from: "localhost") == nil)
    }

    @Test func aCancelledRefreshIsNotAFailureAndRunsAgain() async throws {
        let blog = try url("https://blog.example.com/feed")
        let store = MemorySourceStore([Source(title: "Blog", feedURL: blog, addedAt: now)])
        let reader = CancellingReader()
        let library = SourceLibrary(store: store, reader: reader) { [now] in now }
        await library.refreshIfStale()
        #expect(library.failures.isEmpty)
        #expect(library.failure == nil)
        await library.refreshIfStale()
        #expect(reader.calls == 2)
    }

    @Test func theSameArticleFromTwoFeedsShowsOnce() async throws {
        let reader = MemorySourceReader()
        let all = try url("https://blog.example.com/feed")
        let swift = try url("https://blog.example.com/swift/feed")
        let link = try url("https://blog.example.com/hello")
        for address in [all, swift] {
            let article = SourceArticle(
                id: "hello", sourceID: Source.id(of: address), sourceTitle: "Blog", title: "Hello",
                link: link, publishedAt: now)
            reader.setFeed(.success(SourceFeed(title: "Blog", articles: [article])), for: address)
        }
        let library = SourceLibrary(store: MemorySourceStore(), reader: reader) { [now] in now }
        try await library.add(all)
        try await library.add(swift)
        #expect(library.articles.count == 1)
    }

    @Test func sourceIdentityKeepsThePathCase() throws {
        #expect(Source.id(of: try url("https://WWW.Example.com/Feed/")) == "example.com/Feed")
        #expect(Source.id(of: try url("http://example.com/feed?x=1")) == "example.com/feed?x=1")
    }
}

private final class CancellingReader: SourceReader, Sendable {
    private let count = Mutex(0)

    var calls: Int { count.withLock { $0 } }

    func feed(of source: Source) async throws -> SourceFeed {
        count.withLock { $0 += 1 }
        throw CancellationError()
    }

    func cachedFeed(of source: Source) async -> SourceFeed? { nil }

    func discover(_ address: URL) async throws -> (feedURL: URL, feed: SourceFeed) {
        throw CancellationError()
    }
}
