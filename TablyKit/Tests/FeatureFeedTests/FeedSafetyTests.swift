import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureFeed

@MainActor
struct FeedSafetyTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "feed-\(UUID().uuidString)"))
    }

    @Test func hiddenPostsAndBlockedPeopleStayOutOfTheFeed() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a", "b"]))
        let library = LibraryState(store: MemoryLibraryStore())
        let feed = FeedModel(
            repositories: try stub.repositories(), library: library,
            defaults: try freshDefaults()
        ) { [date] in date }
        await feed.load()
        await library.hide(StubFeed.publication("a"))
        #expect(feed.shownPublications.map(\.id) == ["b"])
        library.askToBlock("filipe")
        await library.blockConfirmed()
        #expect(feed.shownPublications.isEmpty)
        #expect(feed.publications.count == 2)
    }

    @Test func aBlockedTailStillLoadsTheNextPage() async throws {
        var stub = StubFeed()
        var first = StubFeed.page(["a", "b", "c", "d", "e", "f", "g", "h"], next: 2)
        for index in 2..<first.items.count {
            first.items[index].reference = PublicationReference(
                username: "spam", slug: "s\(index)")
        }
        stub.pages[.init(order: .relevant, page: 1)] = .success(first)
        stub.pages[.init(order: .relevant, page: 2)] = .success(
            StubFeed.page(["i", "j"], 2, next: nil))
        let library = LibraryState(store: MemoryLibraryStore())
        library.askToBlock("spam")
        await library.blockConfirmed()
        let feed = FeedModel(
            repositories: try stub.repositories(), library: library,
            defaults: try freshDefaults()
        ) { [date] in date }
        await feed.load()
        #expect(feed.shownPublications.map(\.id) == ["a", "b"])
        await feed.loadMoreIfNeeded(after: StubFeed.publication("b"))
        #expect(feed.shownPublications.map(\.id) == ["a", "b", "i", "j"])
        #expect(feed.hasReachedEnd)
    }

    @Test func aFullyFilteredPageLoadsTheNextOneAndIsNotEmpty() async throws {
        var stub = StubFeed()
        stub.pages[.init(order: .relevant, page: 1)] = .success(StubFeed.page(["a"], next: 2))
        stub.pages[.init(order: .relevant, page: 2)] = .success(
            StubFeed.page(["b"], 2, next: nil))
        let library = LibraryState(store: MemoryLibraryStore())
        await library.hide(StubFeed.publication("a"))
        let feed = FeedModel(
            repositories: try stub.repositories(), library: library,
            defaults: try freshDefaults()
        ) { [date] in date }
        await feed.load()
        #expect(feed.shownPublications.map(\.id) == ["b"])
        #expect(!feed.isEmpty)
    }
}
