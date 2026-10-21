import Foundation

public struct TabNewsClient: Sendable {
    public let server: TabNewsServer
    private let transport: any TabNewsTransport
    private let now: @Sendable () -> Date

    public init(
        server: TabNewsServer = .production,
        transport: any TabNewsTransport = URLSessionTransport(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.server = server
        self.transport = transport
        self.now = now
    }

    public func send<Value>(_ endpoint: Endpoint<Value>, session: String? = nil) async throws
        -> TabNewsResponse<Value>
    {
        let request = try request(for: endpoint, session: session)
        let (data, response) = try await load(request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, let url = request.url else {
            throw TabNewsError.invalidResponse
        }
        let session = SessionCookie(response: http, url: url, now: now())
        guard (200..<300).contains(http.statusCode) else {
            throw failure(status: http.statusCode, data: data, session: session)
        }
        let value: Value
        do {
            value = try endpoint.decode(data)
        } catch {
            throw TabNewsError.decoding(TabNewsCoding.describe(error))
        }
        return TabNewsResponse(
            value: value, status: http.statusCode, page: PageInfo(response: http),
            session: session)
    }

    public func request<Value>(for endpoint: Endpoint<Value>, session: String?) throws
        -> URLRequest
    {
        var request = URLRequest(url: try server.url(path: endpoint.path, query: endpoint.query))
        request.httpMethod = endpoint.method.rawValue
        request.httpShouldHandleCookies = false
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body = endpoint.body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let session {
            request.setValue("\(SessionCookie.name)=\(session)", forHTTPHeaderField: "Cookie")
        }
        return request
    }

    private func load(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await transport.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError {
            throw TabNewsError.transport(error.code)
        } catch let error as CancellationError {
            throw error
        } catch let error as TabNewsError {
            throw error
        } catch {
            throw TabNewsError.invalidResponse
        }
    }

    private func failure(status: Int, data: Data, session: SessionCookie?) -> TabNewsError {
        let decoded = try? TabNewsCoding.decode(TabNewsProblem.self, from: data)
        let problem = decoded.flatMap { $0.name != nil || $0.message != nil ? $0 : nil }
        if status == 401 && session == .cleared { return .sessionExpired(problem) }
        guard let problem else { return .status(status) }
        return .server(status: status, problem: problem)
    }
}
