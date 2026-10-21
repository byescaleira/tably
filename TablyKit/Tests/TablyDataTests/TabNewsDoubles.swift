import Foundation
import TablyAPI
import Testing

@testable import TablyData

actor ScriptedTransport: TabNewsTransport {
    struct Reply: Sendable {
        let status: Int
        let headers: [String: String]
        let body: Data

        static func fixture(_ name: String, status: Int = 200, headers: [String: String] = [:])
            throws -> Reply
        {
            Reply(status: status, headers: headers, body: try Fixture.data(name))
        }

        static func json(_ text: String, status: Int = 200, headers: [String: String] = [:])
            -> Reply
        {
            Reply(status: status, headers: headers, body: Data(text.utf8))
        }
    }

    private var replies: [String: Reply]
    private let failure: URLError?
    private(set) var requests: [URLRequest] = []

    init(_ replies: [String: Reply] = [:], failure: URLError? = nil) {
        self.replies = replies
        self.failure = failure
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        if let failure { throw failure }
        let url = request.url ?? URL(filePath: "/")
        let key = "\(request.httpMethod ?? "GET") \(url.path())"
        guard let reply = replies[key],
            let response = HTTPURLResponse(
                url: url, statusCode: reply.status, httpVersion: "HTTP/1.1",
                headerFields: reply.headers)
        else {
            Issue.record("No scripted reply for \(key)")
            throw URLError(.badServerResponse)
        }
        return (reply.body, response)
    }
}

actor FakeSession: SessionAccess {
    private(set) var current: String?
    private(set) var applied: [SessionCookie] = []
    private(set) var expired = false

    init(token: String? = nil) {
        current = token
    }

    func token() async -> String? { current }

    func apply(_ cookie: SessionCookie) async {
        applied.append(cookie)
        switch cookie {
        case .set(let token, _): current = token
        case .cleared: current = nil
        }
    }

    func expire(token: String?) async {
        guard token == current else { return }
        expired = true
        current = nil
    }
}

enum Fixture {
    static func data(_ name: String) throws -> Data {
        let url = Bundle.module.url(
            forResource: name, withExtension: "json", subdirectory: "Fixtures")
        return try Data(contentsOf: try #require(url))
    }

    static func payload<Value: Decodable & Sendable>(_ type: Value.Type, _ name: String)
        async throws -> Value
    {
        let transport = ScriptedTransport(["GET /api/v1/fixture": try .fixture(name)])
        return try await TabNewsClient(transport: transport).send(
            Endpoint<Value>(.get, ["fixture"])
        ).value
    }

    static func decode<Value: Decodable & Sendable>(_ type: Value.Type, json: String)
        async throws -> Value
    {
        let transport = ScriptedTransport(["GET /api/v1/fixture": .json(json)])
        return try await TabNewsClient(transport: transport).send(
            Endpoint<Value>(.get, ["fixture"])
        ).value
    }

    static func gateway(_ transport: ScriptedTransport, session: FakeSession = FakeSession())
        -> TabNewsGateway
    {
        TabNewsGateway(client: TabNewsClient(transport: transport), session: session)
    }
}
