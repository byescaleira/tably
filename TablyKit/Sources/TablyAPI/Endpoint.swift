import Foundation

public enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case delete = "DELETE"
}

public struct Endpoint<Value: Sendable>: Sendable {
    public let method: HTTPMethod
    public let path: [String]
    public let query: [URLQueryItem]
    public let body: Data?
    let decode: @Sendable (Data) throws -> Value

    init(
        method: HTTPMethod, path: [String], query: [URLQueryItem], body: Data?,
        decode: @escaping @Sendable (Data) throws -> Value
    ) {
        self.method = method
        self.path = path
        self.query = query
        self.body = body
        self.decode = decode
    }
}

extension Endpoint where Value: Decodable {
    public init(_ method: HTTPMethod, _ path: [String], query: [URLQueryItem] = []) {
        self.init(method: method, path: path, query: query, body: nil) {
            try TabNewsCoding.decode(Value.self, from: $0)
        }
    }

    public init(
        _ method: HTTPMethod, _ path: [String], query: [URLQueryItem] = [],
        body: some Encodable
    ) throws {
        let data = try TabNewsCoding.encode(body)
        self.init(method: method, path: path, query: query, body: data) {
            try TabNewsCoding.decode(Value.self, from: $0)
        }
    }
}

extension Endpoint where Value == Data {
    public init(raw path: [String], query: [URLQueryItem] = []) {
        self.init(method: .get, path: path, query: query, body: nil) { $0 }
    }
}
