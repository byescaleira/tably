import Testing
import Foundation
import Nebula
import TablyDomain
@testable import TablyNetworking

// MARK: - Test doubles

/// In-memory `SessionTokenStore` for tests.
final class FakeSessionTokenStore: SessionTokenStore, @unchecked Sendable {
    var token: String?
    init(token: String?) { self.token = token }
    func currentToken() async throws(NebulaError) -> String? { token }
    func store(token: String) async throws(NebulaError) { self.token = token }
    func clear() async throws(NebulaError) { self.token = nil }
}

/// `URLProtocol` stub that returns a canned response for every request.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var responder: ((StubURLProtocol) -> Void)?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { StubURLProtocol.responder?(self) }
    override func stopLoading() {}

    static func respond(_ proto: StubURLProtocol, statusCode: Int, body: Data, headers: [String: String] = [:]) {
        let response = HTTPURLResponse(url: proto.request.url!, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: headers)!
        proto.client?.urlProtocol(proto, didReceive: response, cacheStoragePolicy: .notAllowed)
        proto.client?.urlProtocol(proto, didLoad: body)
        proto.client?.urlProtocolDidFinishLoading(proto)
    }
}

private func makeStubSession() -> URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: config)
}

private func makeClient() -> TablyHTTPClient {
    TablyHTTPClient(
        configuration: NebulaGatewayConfiguration(
            endpoint: URL(string: "https://stub.local/api/v1")!,
            decoder: TablyJSONCodec.decoder,
            encoder: TablyJSONCodec.encoder
        ),
        session: makeStubSession(),
        retryPolicy: NebulaRetryPolicy(maxAttempts: 1)
    )
}

// MARK: - Tests

@Suite("TablyNetworking", .serialized)
struct TablyNetworkingTests {

    // MARK: Pagination parsing (pure)

    @Test("Pagination parser reads Link + X-Pagination-Total-Rows")
    func paginationParsesLinkHeader() {
        let headers: [String: String] = [
            "Link": "<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=2>; rel=\"next\", <https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=4>; rel=\"last\"",
            "X-Pagination-Total-Rows": "100",
        ]
        let p = PaginationParser.parse(headers: headers, perPage: 30, currentPage: 1)
        #expect(p != nil)
        #expect(p?.totalRows == 100)
        #expect(p?.nextPage == 2)
        #expect(p?.lastPage == 4)
        #expect(p?.currentPage == 1)
        #expect(p?.previousPage == nil)
        #expect(p?.hasMore == true)
    }

    @Test("Pagination parser returns nil without total-rows header")
    func paginationNilWithoutTotal() {
        let p = PaginationParser.parse(headers: ["Link": ""], perPage: 30, currentPage: 1)
        #expect(p == nil)
    }

    // MARK: Session interceptor

    @Test("Session interceptor injects Cookie when a token is stored")
    func interceptorInjectsCookie() async throws {
        let interceptor = TablySessionInterceptor(tokenStore: FakeSessionTokenStore(token: "abc123"))
        let adapted = try await interceptor.adapt(TablyEndpoint.currentUser)
        let request = try adapted.urlRequest(against: URL(string: "https://x.local/api/v1"))
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=abc123")
    }

    @Test("Session interceptor is a no-op when no token is stored")
    func interceptorNoOpWhenNoToken() async throws {
        let interceptor = TablySessionInterceptor(tokenStore: FakeSessionTokenStore(token: nil))
        let adapted = try await interceptor.adapt(TablyEndpoint.currentUser)
        let request = try adapted.urlRequest(against: URL(string: "https://x.local/api/v1"))
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
    }

    // MARK: Transport + services

    @Test("HealthService.status decodes a 200 response (no fractional seconds)")
    func statusDecodes() async throws {
        StubURLProtocol.responder = { proto in
            let body = Data("""
                {"updated_at":"2026-07-21T13:25:15Z","dependencies":{"database":{"status":"healthy","max_connections":100,"opened_connections":1,"latency":{"first_query":1.0,"second_query":1.0,"third_query":1.0},"version":"14.0"},"webserver":{"status":"healthy","provider":"local","environment":"development","version":"1.0"}}}
                """.utf8)
            StubURLProtocol.respond(proto, statusCode: 200, body: body)
        }
        let health = TabNewsHealthService(client: makeClient())
        let status = try await health.status()
        #expect(status.dependencies.database.status == "healthy")
        #expect(status.dependencies.database.maxConnections == 100)
        #expect(status.dependencies.webserver.provider == "local")
    }

    @Test("ContentService.listContents decodes items + pagination (with fractional seconds)")
    func listContentsDecodes() async throws {
        StubURLProtocol.responder = { proto in
            let body = Data("""
                [{"id":"11111111-1111-1111-1111-111111111111","owner_id":"22222222-2222-2222-2222-222222222222","parent_id":null,"slug":"hello","title":"Hello","body":"b","status":"published","type":"content","source_url":null,"published_at":"2026-07-20T15:44:52.002Z","deleted_at":null,"owner_username":"user","tabcoins":5,"tabcoins_credit":7,"tabcoins_debit":2,"children_deep_count":0,"created_at":"2026-07-20T15:44:51.997Z","updated_at":"2026-07-20T15:48:21.081Z"}]
                """.utf8)
            let headers = [
                "Link": "<https://www.tabnews.com.br/api/v1/contents?strategy=relevant&page=2>; rel=\"next\"",
                "X-Pagination-Total-Rows": "45",
            ]
            StubURLProtocol.respond(proto, statusCode: 200, body: body, headers: headers)
        }
        let service = TabNewsContentService(client: makeClient())
        let (items, pagination) = try await service.listContents(query: ListContentsQuery(page: 1, perPage: 30))
        #expect(items.count == 1)
        #expect(items.first?.tabcoins == 5)
        #expect(items.first?.status == .published)
        #expect(pagination?.totalRows == 45)
        #expect(pagination?.nextPage == 2)
    }

    @Test("A 4xx response maps to a NebulaError preserving the pt-BR message")
    func maps401ToNebulaError() async throws {
        StubURLProtocol.responder = { proto in
            let body = Data("""
                {"name":"UnauthorizedError","message":"Dados não conferem.","action":null,"type":"unauthorized","statusCode":401,"errorLocationCode":"POST_SESSIONS_EMAIL_OR_PASSWORD_NOT_MATCH"}
                """.utf8)
            StubURLProtocol.respond(proto, statusCode: 401, body: body)
        }
        let users = TabNewsUserService(client: makeClient())
        do {
            _ = try await users.currentUser()
            Issue.record("expected currentUser() to throw")
        } catch let error {
            #expect(error.code.domain == TabNewsErrorDomain.http)
            #expect(error.code.code == 401)
            #expect(error.message == "Dados não conferem.")
            #expect(error.metadata["errorLocationCode"] == "POST_SESSIONS_EMAIL_OR_PASSWORD_NOT_MATCH")
            #expect(error.metadata["name"] == "UnauthorizedError")
        }
    }

    @Test("AuthService.createSession persists the session token")
    func createSessionStoresToken() async throws {
        let store = FakeSessionTokenStore(token: nil)
        StubURLProtocol.responder = { proto in
            let body = Data("""
                {"id":"33333333-3333-3333-3333-333333333333","token":"sess-token-96hex","expires_at":"2026-08-20T13:25:15Z","created_at":"2026-07-21T13:25:15Z","updated_at":"2026-07-21T13:25:15Z"}
                """.utf8)
            StubURLProtocol.respond(proto, statusCode: 201, body: body)
        }
        let auth = TabNewsAuthService(client: makeClient(), sessionStore: store)
        let session = try await auth.createSession(email: "a@b.com", password: "password")
        #expect(session.token == "sess-token-96hex")
        #expect(store.token == "sess-token-96hex")
    }

    @Test("createSession endpoint encodes email/password as JSON POST to /sessions")
    func createSessionEndpointBody() throws {
        let request = try TablyEndpoint.createSession(email: "a@b.com", password: "p")
            .urlRequest(against: URL(string: "https://x.local/api/v1"))
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString.hasSuffix("/api/v1/sessions") == true)
        let body = try #require(request.httpBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: String])
        #expect(json["email"] == "a@b.com")
        #expect(json["password"] == "p")
    }
}