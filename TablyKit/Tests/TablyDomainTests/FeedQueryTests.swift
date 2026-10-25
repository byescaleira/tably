import Foundation
import TablyDomain
import Testing

struct FeedQueryTests {
    @Test func startsAtTheFirstPageOfRelevantPosts() {
        let query = FeedQuery()
        #expect(query.order == .relevant)
        #expect(query.scope == .posts)
        #expect(query.page == 1)
        #expect(query.pageSize == 30)
    }

    @Test(arguments: [(0, 1), (-3, 1), (4, 4)])
    func neverAsksForAPageBeforeTheFirst(page: Int, expected: Int) {
        #expect(FeedQuery(page: page).page == expected)
    }

    @Test(arguments: [(0, 1), (250, 100), (50, 50)])
    func keepsThePageSizeWithinTheServerLimits(size: Int, expected: Int) {
        #expect(FeedQuery(pageSize: size).pageSize == expected)
    }

    @Test func movesToAnotherPageKeepingTheRest() {
        let query = FeedQuery(order: .new, scope: .comments, pageSize: 10).next(3)
        #expect(query == FeedQuery(order: .new, scope: .comments, page: 3, pageSize: 10))
    }

    @Test func aPageWithANextPageHasMore() {
        #expect(Page(items: ["a"], page: 1, nextPage: 2).hasMore)
        #expect(!Page(items: ["a"], page: 2).hasMore)
        #expect(Page<String>(items: [], page: 1).source == .network)
    }
}
