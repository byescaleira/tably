import Foundation
import TablyAPI
import Testing

struct PageInfoTests {
    private func page(_ headers: [String: String]) async throws -> PageInfo? {
        let transport = StubTransport(headers: headers, json: "{}")
        return try await TabNewsClient(transport: transport).send(
            Endpoint<Probe>(.get, ["contents"])
        ).page
    }

    @Test func readsEveryLinkAndTheTotal() async throws {
        let link = [
            #"<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=1&per_page=30>; rel="first""#,
            #"<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=2&per_page=30>; rel="prev""#,
            #"<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=4&per_page=30>; rel="next""#,
            #"<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=9&per_page=30>; rel="last""#,
        ].joined(separator: ", ")
        let page = try #require(try await page(["Link": link, "X-Pagination-Total-Rows": "254"]))
        #expect(page == PageInfo(totalRows: 254, first: 1, previous: 2, next: 4, last: 9))
        #expect(page.hasMore)
    }

    @Test func theLastPageHasNoNext() async throws {
        let link = [
            #"<https://www.tabnews.com.br/api/v1/users?page=1&per_page=100>; rel="first""#,
            #"<https://www.tabnews.com.br/api/v1/users?page=1&per_page=100>; rel="last""#,
        ].joined(separator: ", ")
        let page = try #require(try await page(["Link": link, "X-Pagination-Total-Rows": "12"]))
        #expect(page == PageInfo(totalRows: 12, first: 1, last: 1))
        #expect(!page.hasMore)
    }

    @Test func readsTheHeadersInAnyCase() async throws {
        let page = try await page(["x-pagination-total-rows": "3"])
        #expect(page == PageInfo(totalRows: 3))
    }

    @Test func noPaginationHeadersMeansNoPage() async throws {
        #expect(try await page([:]) == nil)
    }
}
