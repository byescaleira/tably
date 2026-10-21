import Foundation
import TablyAPI
import Testing

actor StubTransport: TabNewsTransport {
    enum Reply {
        case http(status: Int, headers: [String: String], body: Data)
        case failure(any Error)
        case notHTTP
    }

    private let reply: Reply
    private(set) var requests: [URLRequest] = []

    init(_ reply: Reply) {
        self.reply = reply
    }

    init(status: Int = 200, headers: [String: String] = [:], fixture: String) throws {
        self.init(.http(status: status, headers: headers, body: try Fixture.data(fixture)))
    }

    init(status: Int = 200, headers: [String: String] = [:], json: String = "{}") {
        self.init(.http(status: status, headers: headers, body: Data(json.utf8)))
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        let url = request.url ?? URL(filePath: "/")
        switch reply {
        case .http(let status, let headers, let body):
            guard
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)
            else { throw URLError(.badServerResponse) }
            return (body, response)
        case .failure(let error):
            throw error
        case .notHTTP:
            return (
                Data(),
                URLResponse(
                    url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
            )
        }
    }
}

enum Fixture {
    static func data(_ name: String) throws -> Data {
        let url = Bundle.module.url(
            forResource: name, withExtension: "json", subdirectory: "Fixtures")
        return try Data(contentsOf: try #require(url))
    }
}

struct Probe: Decodable, Sendable {
    let ownerUsername: String?
    let createdAt: Date?
    let updatedAt: Date?
    let childrenDeepCount: Int?
}

struct ProbeBody: Encodable, Sendable {
    let parentId: String
    let title: String
}
