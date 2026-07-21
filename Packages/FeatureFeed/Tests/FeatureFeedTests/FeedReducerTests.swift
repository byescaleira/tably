import Testing
import Foundation
import TablyDomain
@testable import FeatureFeed

@Suite("FeedReducer")
struct FeedReducerTests {

    // MARK: - Fixtures

    private static func content(id: String, title: String?, body: String = "body") -> Content {
        Content(
            id: UUID(uuidString: id)!,
            ownerId: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            slug: "slug-\(id.suffix(4))",
            title: title,
            body: body,
            status: .published,
            type: .content,
            ownerUsername: "user",
            tabcoins: 1,
            tabcoinsCredit: 1,
            tabcoinsDebit: 0,
            childrenDeepCount: 0,
            createdAt: Date(timeIntervalSince1970: 1_753_016_091),
            updatedAt: Date(timeIntervalSince1970: 1_753_016_500)
        )
    }

    private static let page1 = Pagination(currentPage: 1, perPage: 30, totalRows: 60, lastPage: 2, nextPage: 2, previousPage: nil)
    private static let page2 = Pagination(currentPage: 2, perPage: 30, totalRows: 60, lastPage: 2, nextPage: nil, previousPage: 1)

    // MARK: - Intent actions

    @Test("load sets loading phase and clears the error")
    func loadSetsLoading() {
        var state = FeedState()
        state.error = NebulaError(code: .init(domain: "x", code: 1), kind: .unknown, message: "old")
        FeedReducer.reduce(&state, .load(.new))
        #expect(state.phase == .loading)
        #expect(state.strategy == .new)
        #expect(state.error == nil)
    }

    @Test("loadMore is a no-op when there is no next page")
    func loadMoreNoNextPage() {
        var state = FeedState()
        state.phase = .loaded
        state.pagination = Self.page2 // nextPage nil
        FeedReducer.reduce(&state, .loadMore)
        #expect(state.phase == .loaded) // unchanged
    }

    @Test("loadMore is a no-op when a load is already in flight")
    func loadMoreGuardedWhileLoading() {
        var state = FeedState()
        state.phase = .loading
        state.pagination = Self.page1
        FeedReducer.reduce(&state, .loadMore)
        #expect(state.phase == .loading) // unchanged
    }

    @Test("loadMore sets loadingMore when a next page exists")
    func loadMoreProceeds() {
        var state = FeedState()
        state.phase = .loaded
        state.pagination = Self.page1
        FeedReducer.reduce(&state, .loadMore)
        #expect(state.phase == .loadingMore)
    }

    // MARK: - Result actions

    @Test("feedLoaded replaces items, sets pagination, and clears the error")
    func feedLoadedReplaces() {
        var state = FeedState()
        state.items = [FeedItem(content: Self.content(id: "11111111-1111-1111-1111-111111111111", title: "old"))]
        state.error = NebulaError(code: .init(domain: "x", code: 1), kind: .unknown, message: "old")

        let items = [Self.content(id: "33333333-3333-3333-3333-333333333333", title: "new")]
        FeedReducer.reduce(&state, .feedLoaded(items: items, pagination: Self.page1, strategy: .relevant))

        #expect(state.phase == .loaded)
        #expect(state.items.count == 1)
        #expect(state.items.first?.title == "new")
        #expect(state.pagination == Self.page1)
        #expect(state.error == nil)
    }

    @Test("moreLoaded appends the next page and dedups by id")
    func moreLoadedAppendsAndDedups() {
        var state = FeedState()
        state.items = [FeedItem(content: Self.content(id: "11111111-1111-1111-1111-111111111111", title: "a"))]
        state.pagination = Self.page1
        state.phase = .loadingMore

        // Page 2 carries one new item plus a duplicate of page 1's id.
        let items = [
            Self.content(id: "11111111-1111-1111-1111-111111111111", title: "a-dup"),
            Self.content(id: "44444444-4444-4444-4444-444444444444", title: "b"),
        ]
        FeedReducer.reduce(&state, .moreLoaded(items: items, pagination: Self.page2))

        #expect(state.phase == .loaded)
        #expect(state.items.count == 2) // dedup dropped the duplicate
        #expect(state.items.map(\.title) == ["a", "b"])
        #expect(state.pagination == Self.page2)
    }

    @Test("failed with an empty list drops to .failed")
    func failedEmptyDropsToFailed() {
        var state = FeedState()
        state.phase = .loading
        let err = NebulaError(code: .init(domain: "x", code: 503), kind: .network, message: "boom")
        FeedReducer.reduce(&state, .failed(err))
        #expect(state.phase == .failed)
        #expect(state.error?.message == "boom")
    }

    @Test("failed with existing items keeps them visible and records the error")
    func failedKeepsItems() {
        var state = FeedState()
        state.phase = .loadingMore
        state.items = [FeedItem(content: Self.content(id: "11111111-1111-1111-1111-111111111111", title: "a"))]
        let err = NebulaError(code: .init(domain: "x", code: 503), kind: .network, message: "boom")
        FeedReducer.reduce(&state, .failed(err))
        #expect(state.phase == .loaded) // items stay
        #expect(state.items.count == 1)
        #expect(state.error?.message == "boom")
    }

    @Test("FeedItem falls back to a body excerpt when the post has no title")
    func feedItemTitleFallback() {
        let c = Self.content(id: "55555555-5555-5555-5555-555555555555", title: nil, body: String(repeating: "x", count: 100))
        let item = FeedItem(content: c)
        #expect(item.title.count == 80)
    }
}