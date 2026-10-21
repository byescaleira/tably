import Foundation
import TablyAPI
import Testing

struct ContentRoutesTests {
    private let client = TabNewsClient(transport: StubTransport())
    private let base = "https://www.tabnews.com.br/api/v1"

    private func request<Value>(_ endpoint: Endpoint<Value>) throws -> URLRequest {
        try client.request(for: endpoint, session: "token")
    }

    private func body(_ request: URLRequest) throws -> String {
        String(decoding: try #require(request.httpBody), as: UTF8.self)
    }

    @Test func listsTheGlobalFeedWithoutQueryByDefault() throws {
        let request = try request(TabNewsRoutes.contents())
        #expect(request.url?.absoluteString == "\(base)/contents")
        #expect(request.httpMethod == "GET")
    }

    @Test func sendsTheListQueryInTheServerOrder() throws {
        let query = ContentListQuery(
            strategy: .new, withRoot: false, withChildren: true, page: 3, perPage: 50)
        let request = try request(TabNewsRoutes.contents(query))
        #expect(
            request.url?.absoluteString
                == "\(base)/contents?strategy=new&with_root=false&with_children=true&page=3&per_page=50"
        )
    }

    @Test func listsAUsersContents() throws {
        let request = try request(
            TabNewsRoutes.contents(of: "rafaelescaleira", ContentListQuery(page: 2)))
        #expect(request.url?.absoluteString == "\(base)/contents/rafaelescaleira?page=2")
    }

    @Test(arguments: [
        ("", "GET"), ("/children", "GET"), ("/parent", "GET"), ("/root", "GET"),
    ])
    func readsAContentAndItsRelatives(suffix: String, method: String) throws {
        let endpoint: URLRequest
        switch suffix {
        case "/children":
            endpoint = try request(TabNewsRoutes.children(username: "user", slug: "post"))
        case "/parent": endpoint = try request(TabNewsRoutes.parent(username: "user", slug: "post"))
        case "/root": endpoint = try request(TabNewsRoutes.root(username: "user", slug: "post"))
        default: endpoint = try request(TabNewsRoutes.content(username: "user", slug: "post"))
        }
        #expect(endpoint.url?.absoluteString == "\(base)/contents/user/post\(suffix)")
        #expect(endpoint.httpMethod == method)
        #expect(endpoint.httpBody == nil)
    }

    @Test func asksForTheThumbnailAndTheFeedAsRawBytes() throws {
        let thumbnail = try request(TabNewsRoutes.thumbnail(username: "user", slug: "post"))
        #expect(thumbnail.url?.absoluteString == "\(base)/contents/user/post/thumbnail")
        #expect(thumbnail.value(forHTTPHeaderField: "Accept") == "image/png")
        let rss = try request(TabNewsRoutes.rss())
        #expect(rss.url?.absoluteString == "\(base)/contents/rss")
        #expect(rss.value(forHTTPHeaderField: "Accept") == "application/rss+xml, text/xml")
    }

    @Test func createsARootPostWithTitleBodyAndStatus() throws {
        let content = NewContentBody(title: "Olá", body: "Primeiro post", status: .published)
        let request = try request(try TabNewsRoutes.createContent(content))
        #expect(request.url?.absoluteString == "\(base)/contents")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(
            try body(request) == #"{"body":"Primeiro post","status":"published","title":"Olá"}"#)
    }

    @Test func createsACommentWithTheParent() throws {
        let content = NewContentBody(parentId: "parent", body: "Concordo", status: .published)
        let request = try request(try TabNewsRoutes.createContent(content))
        #expect(
            try body(request) == #"{"body":"Concordo","parent_id":"parent","status":"published"}"#)
    }

    @Test func editsOnlyTheFieldsThatChanged() throws {
        let request = try request(
            try TabNewsRoutes.updateContent(
                username: "user", slug: "post",
                ContentUpdateBody(body: "Texto novo", sourceUrl: "https://exemplo.com")))
        #expect(request.url?.absoluteString == "\(base)/contents/user/post")
        #expect(request.httpMethod == "PATCH")
        #expect(try body(request) == #"{"body":"Texto novo","source_url":"https:\/\/exemplo.com"}"#)
    }

    @Test func createsAnAdWithItsSlugAndType() throws {
        let content = NewContentBody(
            slug: "curso", title: "Curso", body: "Aprenda Swift", status: .published, type: .ad)
        let request = try request(try TabNewsRoutes.createContent(content))
        #expect(
            try body(request)
                == #"{"body":"Aprenda Swift","slug":"curso","status":"published","title":"Curso","type":"ad"}"#
        )
    }

    @Test func removesTheSourceLinkWithAnExplicitNull() throws {
        let edit = ContentUpdateBody(removesSourceUrl: true)
        #expect(!edit.isEmpty)
        let request = try request(
            try TabNewsRoutes.updateContent(username: "user", slug: "post", edit))
        #expect(try body(request) == #"{"source_url":null}"#)
    }

    @Test func refusesAnEmptyEdit() {
        #expect(throws: TabNewsError.invalidRequest) {
            try TabNewsRoutes.updateContent(username: "user", slug: "post", ContentUpdateBody())
        }
    }

    @Test func deletesByPatchingTheStatus() throws {
        let request = try request(try TabNewsRoutes.deleteContent(username: "user", slug: "post"))
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.absoluteString == "\(base)/contents/user/post")
        #expect(try body(request) == #"{"status":"deleted"}"#)
    }

    @Test(arguments: [TabcoinsTransaction.credit, .debit])
    func ratesWithTheTransactionType(transaction: TabcoinsTransaction) throws {
        let request = try request(
            try TabNewsRoutes.rateContent(username: "user", slug: "post", transaction))
        #expect(request.url?.absoluteString == "\(base)/contents/user/post/tabcoins")
        #expect(request.httpMethod == "POST")
        #expect(try body(request) == #"{"transaction_type":"\#(transaction.rawValue)"}"#)
    }
}
