import Foundation

public struct TabNewsServer: Hashable, Sendable {
    public let scheme: String
    public let host: String
    public let basePath: String

    public init(scheme: String = "https", host: String, basePath: String = "/api/v1") {
        self.scheme = scheme
        self.host = host
        self.basePath = basePath
    }

    public static let production = TabNewsServer(host: "www.tabnews.com.br")

    func url(path: [String], query: [URLQueryItem]) throws -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.percentEncodedPath = basePath + path.map { "/" + Self.encode($0) }.joined()
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw TabNewsError.invalidRequest }
        return url
    }

    private static func encode(_ segment: String) -> String {
        let allowed = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))
        return segment.addingPercentEncoding(withAllowedCharacters: allowed) ?? segment
    }
}
