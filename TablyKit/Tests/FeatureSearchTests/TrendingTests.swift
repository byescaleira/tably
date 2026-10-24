import FeatureCore
import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import FeatureSearch

@MainActor
struct TrendingTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_792_587_605)

    private static func post(_ id: String, _ title: String, hoursAgo: Double, tabcoins: Int = 0)
        -> Publication
    {
        var post = Publication(
            id: id, reference: PublicationReference(username: "ana", slug: "post-\(id)"))
        post.title = title
        post.publishedAt = now.addingTimeInterval(-hoursAgo * 3_600)
        post.tabcoins = TabcoinTotals(balance: tabcoins)
        return post
    }

    @Test func collectsPagesUntilThePeriodStartsAndRanksTopics() async throws {
        let feed = PagedFeed(pages: [
            1: [
                Self.post("1", "Swift no Linux", hoursAgo: 1, tabcoins: 10),
                Self.post("2", "Swift e Rust", hoursAgo: 5, tabcoins: 3),
            ],
            2: [
                Self.post("3", "Linux no servidor", hoursAgo: 20),
                Self.post("4", "Swift antigo", hoursAgo: 30),
            ],
            3: [Self.post("5", "Nunca lido", hoursAgo: 40)],
        ])
        let state = TrendingState(publications: feed, cache: MemoryTopicCache()) { Self.now }
        await state.load(.day)
        let snapshot = try #require(state.snapshots[.day])
        #expect(feed.requested == [1, 2])
        #expect(feed.cachedRequests == 0)
        #expect(snapshot.postCount == 3)
        #expect(snapshot.topics.first?.key == "swift")
        #expect(snapshot.items(of: "swift").map(\.id) == ["post:1", "post:2"])
    }

    @Test func sourcesArticlesJoinTheTopics() async throws {
        let feedURL = try #require(URL(string: "https://blog.example.com/feed"))
        let reader = MemorySourceReader()
        let article = SourceArticle(
            id: "a", sourceID: Source.id(of: feedURL), sourceTitle: "Blog", title: "Kubernetes",
            publishedAt: Self.now.addingTimeInterval(-3_600))
        reader.setFeed(.success(SourceFeed(title: "Blog", articles: [article])), for: feedURL)
        let library = SourceLibrary(
            store: MemorySourceStore([Source(title: "Blog", feedURL: feedURL, addedAt: Self.now)]),
            reader: reader
        ) { Self.now }
        let feed = PagedFeed(pages: [1: [Self.post("1", "Kubernetes", hoursAgo: 2)]])
        let state = TrendingState(
            publications: feed, cache: MemoryTopicCache(), sources: library
        ) { Self.now }
        await state.load(.week)
        let snapshot = try #require(state.snapshots[.week])
        #expect(snapshot.articleCount == 1)
        #expect(snapshot.items(of: "kubernetes").count == 2)
    }

    @Test func offlineShowsTheSavedTopicsAndFailsOnlyWithout() async throws {
        let cache = MemoryTopicCache()
        await cache.save(
            [Self.post("1", "Swift", hoursAgo: 1), Self.post("2", "Swift", hoursAgo: 2)],
            for: .week)
        let offline = PagedFeed(pages: [:], failure: .offline)
        let state = TrendingState(publications: offline, cache: cache) { Self.now }
        await state.load(.week)
        #expect(state.snapshots[.week]?.topics.map(\.key) == ["swift"])
        #expect(state.failure(.week) == nil)
        await state.load(.day)
        #expect(state.failure(.day) == .offline)
    }

    @Test func thePeriodIsRememberedAndOpensTheTopic() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let state = TrendingState(publications: PagedFeed(pages: [:]), cache: MemoryTopicCache())
        let model = TrendingModel(state: state, defaults: defaults)
        #expect(model.period == .week)
        #expect(model.isLoading)
        model.period = .month
        #expect(TrendingModel(state: state, defaults: defaults).period == .month)
        let topic = Topic(key: "ia", title: "IA", relevance: 3, count: 4)
        #expect(
            model.reference(of: topic) == TopicReference(key: "ia", title: "IA", period: .month))
        #expect(model.label(of: topic) == "IA, in 4 posts")
    }

    @Test func theTopTopicsAreHighlightedAndBiggerOnesHeavier() {
        let state = TrendingState(publications: PagedFeed(pages: [:]), cache: MemoryTopicCache())
        let model = TrendingModel(state: state)
        let examples = model.examples
        #expect(model.tier(of: examples[0]) == .highlighted)
        #expect(model.tier(of: examples[TrendingModel.highlightedCount]) == .regular)
        #expect(TrendingModel.weight(of: 2.5) > TrendingModel.weight(of: 1.5))
        #expect(TrendingModel.weight(of: 1.5) > TrendingModel.weight(of: 1))
        let arranged = model.arranged(isAccessibilitySize: false)
        #expect(arranged[arranged.count / 2] == examples[0])
        #expect(model.arranged(isAccessibilitySize: true) == examples)
    }
}

final class PagedFeed: PublicationRepository {
    private let pages: [Int: [Publication]]
    private let failure: TablyError?
    private let log = Mutex<[FeedQuery]>([])

    init(pages: [Int: [Publication]], failure: TablyError? = nil) {
        self.pages = pages
        self.failure = failure
    }

    var requested: [Int] { log.withLock { $0.map(\.page) } }
    var cachedRequests: Int { log.withLock { $0.filter(\.isCached).count } }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        log.withLock { $0.append(query) }
        if let failure { throw failure }
        let next = pages[query.page + 1] == nil ? nil : query.page + 1
        return Page(items: pages[query.page] ?? [], page: query.page, nextPage: next)
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        throw TablyError.missingRecord
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] { [] }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data { Data() }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.missingRecord
    }

    func delete(_ reference: PublicationReference) async throws {}

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        TabcoinTotals()
    }
}
