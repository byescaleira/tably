import Foundation
import TablyAPI
import Testing

struct TabNewsRequestTests {
    private let client = TabNewsClient(transport: StubTransport())

    @Test func buildsTheURLFromTheBasePathSegmentsAndQuery() throws {
        let endpoint = Endpoint<Probe>(
            .get, ["contents", "filipedeschamps"],
            query: [
                URLQueryItem(name: "strategy", value: "new"),
                URLQueryItem(name: "page", value: "2"),
            ])
        let request = try client.request(for: endpoint, session: nil)
        #expect(
            request.url?.absoluteString
                == "https://www.tabnews.com.br/api/v1/contents/filipedeschamps?strategy=new&page=2")
        #expect(request.httpMethod == "GET")
    }

    @Test func encodesEachPathSegment() throws {
        let endpoint = Endpoint<Probe>(.get, ["contents", "user", "a slug/with?marks"])
        let request = try client.request(for: endpoint, session: nil)
        #expect(
            request.url?.absoluteString
                == "https://www.tabnews.com.br/api/v1/contents/user/a%20slug%2Fwith%3Fmarks")
    }

    @Test func readsWithoutABodyOrContentType() throws {
        let request = try client.request(for: Endpoint<Probe>(.get, ["status"]), session: nil)
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == nil)
        #expect(request.httpBody == nil)
    }

    @Test func writesJSONWithSnakeCaseKeysAndTheJSONContentType() throws {
        let endpoint = try Endpoint<Probe>(
            .post, ["contents"], body: ProbeBody(parentId: "abc", title: "Olá"))
        let request = try client.request(for: endpoint, session: nil)
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let body = try #require(request.httpBody)
        #expect(String(decoding: body, as: UTF8.self) == #"{"parent_id":"abc","title":"Olá"}"#)
    }

    @Test func editsWithTheJSONContentTypeToo() throws {
        let endpoint = try Endpoint<Probe>(
            .patch, ["contents", "user", "slug"], body: ProbeBody(parentId: "abc", title: "Novo"))
        let request = try client.request(for: endpoint, session: "token")
        #expect(request.httpMethod == "PATCH")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=token")
    }

    @Test func sendsTheSessionOnlyAsTheCookieHeader() throws {
        let request = try client.request(for: Endpoint<Probe>(.get, ["user"]), session: "token")
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=token")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(!request.httpShouldHandleCookies)
    }

    @Test func leavesTheCookieOutWithoutASession() throws {
        let request = try client.request(for: Endpoint<Probe>(.get, ["user"]), session: nil)
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
    }

    @Test func usesAnotherServerWhenGivenOne() throws {
        let local = TabNewsClient(
            server: TabNewsServer(scheme: "http", host: "localhost"), transport: StubTransport())
        let request = try local.request(for: Endpoint<Probe>(.get, ["status"]), session: nil)
        #expect(request.url?.absoluteString == "http://localhost/api/v1/status")
    }
}
