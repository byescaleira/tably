import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureFeed

@MainActor
struct FeedModelTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "feed-\(UUID().uuidString)"))
    }

    private func model(_ stub: StubFeed, defaults: UserDefaults? = nil) throws -> FeedModel {
        let defaults = try defaults ?? freshDefaults()
        return FeedModel(repositories: try stub.repositories(), defaults: defaults) {
            [date] in date
        }
    }

    @Test func loadsTheFirstPageOfTheChosenOrder() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a", "b"], next: 2))
        let feed = try model(stub)
        #expect(feed.isLoading)
        await feed.load()
        #expect(feed.publications.map(\.id) == ["a", "b"])
        #expect(feed.nextPage == 2)
        #expect(feed.phase == .loaded)
        #expect(!feed.hasReachedEnd)
    }

    @Test func appendsTheNextPageWithoutRepeats() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a", "b"], next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .success(
            StubFeed.page(["b", "c", "c"], 2, next: nil))
        let feed = try model(stub)
        await feed.load()
        await feed.loadMore()
        #expect(feed.publications.map(\.id) == ["a", "b", "c"])
        #expect(feed.hasReachedEnd)
        #expect(feed.suggestsRecent)
    }

    @Test func prefetchesOnlyNearTheEnd() async throws {
        var stub = StubFeed()
        let ids = (0..<10).map(String.init)
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(ids, next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .success(StubFeed.page(["x"], 2))
        let feed = try model(stub)
        await feed.load()
        await feed.loadMoreIfNeeded(after: feed.publications[3])
        #expect(feed.publications.count == 10)
        await feed.loadMoreIfNeeded(after: feed.publications[5])
        #expect(feed.publications.count == 11)
    }

    @Test func aFailedNextPageKeepsTheListAndOffersRetry() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .failure(.offline)
        let feed = try model(stub)
        await feed.load()
        await feed.loadMore()
        #expect(feed.publications.map(\.id) == ["a"])
        #expect(feed.moreError == .offline)
        #expect(feed.failure == nil)
    }

    @Test func aFailedFirstPageShowsTheReason() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .failure(.offline)
        let feed = try model(stub)
        await feed.load()
        #expect(feed.failure == .offline)
        #expect(feed.failureTitle == String(appLocalized: "No connection"))
        #expect(!feed.failureDescription.isEmpty)
    }

    @Test func aCachedPageSaysItIsOffline() async throws {
        var stub = StubFeed()
        var page = StubFeed.page(["a"])
        page.source = .cache(date.addingTimeInterval(-3 * 3_600))
        stub.pages[.init(order: .relevant, page: 1)] = .success(page)
        let feed = try model(stub)
        await feed.load()
        #expect(feed.offlineText?.isEmpty == false)
    }

    @Test func remembersTheOrderAndLoadsIt() async throws {
        let defaults = try freshDefaults()
        var stub = StubFeed()
        stub.pages[.init(order: .new, page: 1)] = .success(StubFeed.page(["n"]))
        let feed = try model(stub, defaults: defaults)
        feed.showRecent()
        await feed.load()
        #expect(feed.publications.map(\.id) == ["n"])
        #expect(try model(stub, defaults: defaults).order == .new)
        #expect(!feed.suggestsRecent)
    }

    @Test func refreshesOnlyAfterTenMinutes() async throws {
        let clock = TestClock(date)
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"]))
        let feed = FeedModel(
            repositories: try stub.repositories(),
            defaults: try freshDefaults()
        ) { clock.now }
        await feed.refreshIfStale()
        #expect(stub.requests.value == 0)
        await feed.load()
        clock.advance(by: 60)
        await feed.refreshIfStale()
        #expect(stub.requests.value == 1)
        clock.advance(by: FeedModel.staleInterval)
        await feed.refreshIfStale()
        #expect(stub.requests.value == 2)
    }

    @Test func anEmptyFeedIsNotAFailure() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page([]))
        let feed = try model(stub)
        await feed.load()
        #expect(feed.isEmpty)
        #expect(feed.failure == nil)
        #expect(!feed.hasReachedEnd)
    }

    @Test func changingTheOrderClearsTheOldList() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        let feed = try model(stub)
        await feed.load()
        feed.order = .new
        #expect(feed.publications.isEmpty)
        #expect(feed.isLoading)
        #expect(feed.nextPage == nil)
        feed.order = .new
        #expect(feed.isLoading)
    }

    @Test func aFailedRefreshKeepsTheListAndOffersRetry() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        let feed = try model(stub)
        await feed.load()
        stub.outage.turnOn()
        await feed.load()
        #expect(feed.publications.map(\.id) == ["a"])
        #expect(feed.refreshError == .serverUnavailable)
        #expect(feed.footerError == .serverUnavailable)
        #expect(!feed.footerErrorDescription.isEmpty)
        #expect(feed.failure == nil)
        #expect(!feed.showsEmptyState)
        await feed.loadMoreIfNeeded(after: feed.publications[0])
        #expect(stub.requests.value == 2)
    }

    @Test func refreshingWhileAPageLoadsLetsPagingContinue() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .success(StubFeed.page(["b"], 2))
        stub.gatedPage = 2
        let feed = try model(stub)
        await feed.load()
        let paging = Task { await feed.loadMore() }
        await stub.gate.untilWaiting()
        #expect(feed.isLoadingMore)
        await feed.load()
        #expect(!feed.isLoadingMore)
        stub.gate.open()
        await paging.value
        #expect(!feed.isLoadingMore)
        #expect(feed.publications.map(\.id) == ["a"])
        await feed.loadMore()
        #expect(feed.publications.map(\.id) == ["a", "b"])
    }

    @Test func comingBackKeepsTheLoadedPages() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .success(StubFeed.page(["b"], 2))
        let feed = try model(stub)
        await feed.start(generation: 0)
        await feed.loadMore()
        await feed.start(generation: 0)
        #expect(stub.requests.value == 2)
        #expect(feed.publications.map(\.id) == ["a", "b"])
        await feed.start(generation: 1)
        #expect(stub.requests.value == 3)
        #expect(feed.publications.map(\.id) == ["a"])
    }

    @Test func anEmptyRelevantFeedOffersRecent() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page([]))
        stub.pages[.init(order: .new, page: 1)] = .success(StubFeed.page(["n"]))
        let feed = try model(stub)
        await feed.load()
        #expect(feed.showsEmptyState)
        #expect(feed.emptyStateActionTitle == String(appLocalized: "See Recent"))
        await feed.emptyStateAction()
        #expect(feed.order == .new)
        await feed.load()
        #expect(!feed.showsEmptyState)
    }

    @Test func aFailureOffersTryAgain() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .failure(.offline)
        let feed = try model(stub)
        await feed.load()
        #expect(feed.showsEmptyState)
        #expect(feed.emptyStateTitle == feed.failureTitle)
        #expect(feed.emptyStateActionTitle == String(appLocalized: "Try Again"))
        #expect(feed.examples.count == 2)
        #expect(feed.examples[0].domain == "github.com")
        #expect(feed.examples.allSatisfy { !$0.title.isEmpty && !$0.details.isEmpty })
        await feed.emptyStateAction()
        #expect(feed.order == .relevant)
        #expect(stub.requests.value == 2)
    }
}
