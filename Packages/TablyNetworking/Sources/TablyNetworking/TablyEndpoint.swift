import Foundation
import Nebula
import TablyDomain

/// One case per TabNews API route — the single place that owns the wire shape
/// (method, path, query, headers, body, cache policy). Conforms to
/// ``NebulaHTTPEndpoint`` by delegating ``urlRequest(against:)`` to a
/// ``NebulaHTTPRequest`` built per case.
public enum TablyEndpoint: NebulaHTTPEndpoint, Sendable {
    // sessions
    case createSession(email: String, password: String)
    case deleteSession
    case currentUser
    // users
    case createUser(email: String, password: String, username: String)
    case getUser(username: String)
    case updateUser(username: String, body: UpdateUserBody)
    case banUser(username: String, banType: BanType)
    // contents
    case listContents(ListContentsQuery)
    case getContent(username: String, slug: String)
    case createContent(CreateContentBody)
    case updateContent(username: String, slug: String, body: UpdateContentBody)
    case deleteContent(username: String, slug: String, mode: ContentDeleteMode)
    case children(username: String, slug: String)
    case parent(username: String, slug: String)
    case root(username: String, slug: String)
    case thumbnail(username: String, slug: String)
    case vote(username: String, slug: String, transaction: TransactionType)
    // lifecycle
    case activate(tokenId: UUID)
    case confirmEmail(tokenId: UUID)
    case requestRecovery(email: String)
    case resetPassword(tokenId: UUID, password: String)
    // ads / health / analytics
    case sponsored
    case status
    case analytics(resource: AnalyticsResource)
    // misc (mapped; not yet backed by a domain service)
    case rss
    case swr

    // MARK: NebulaHTTPEndpoint

    public func urlRequest(against baseURL: URL?) throws -> URLRequest {
        try makeRequest().urlRequest(against: baseURL)
    }

    public var cachePolicy: NebulaHTTPCachePolicy {
        switch self {
        // Mutating / auth endpoints: TabNews marks these no-store; bypass any
        // local cache and always hit the network.
        case .createSession, .deleteSession, .createUser, .updateUser, .banUser,
             .createContent, .updateContent, .deleteContent, .vote,
             .activate, .confirmEmail, .requestRecovery, .resetPassword:
            return .bypass
        // Read endpoints: delegate to URLSession's native HTTP cache so the
        // server's `s-maxage` + stale-while-revalidate directives apply.
        case .listContents, .getContent, .currentUser, .getUser,
             .children, .parent, .root, .thumbnail,
             .sponsored, .status, .analytics, .rss, .swr:
            return .protocolDefault
        }
    }

    // MARK: Request builder

    private func makeRequest() throws -> NebulaHTTPRequest {
        switch self {
        // sessions
        case .createSession(let email, let password):
            return .init(method: .post, path: "sessions", headers: acceptJSON,
                         body: try .json(["email": email, "password": password], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .deleteSession:
            return .init(method: .delete, path: "sessions", headers: acceptJSON, cachePolicy: cachePolicy)
        case .currentUser:
            return .init(method: .get, path: "user", headers: acceptJSON, cachePolicy: cachePolicy)

        // users
        case .createUser(let email, let password, let username):
            return .init(method: .post, path: "users", headers: acceptJSON,
                         body: try .json(["email": email, "password": password, "username": username], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .getUser(let username):
            return .init(method: .get, path: "users/\(username)", headers: acceptJSON, cachePolicy: cachePolicy)
        case .updateUser(let username, let body):
            return .init(method: .patch, path: "users/\(username)", headers: acceptJSON,
                         body: try .json(body, using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .banUser(let username, let banType):
            return .init(method: .patch, path: "users/\(username)", headers: acceptJSON,
                         body: try .json(["ban_type": banType.rawValue], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)

        // contents
        case .listContents(let query):
            return .init(method: .get, path: "contents", query: query.queryItems,
                         headers: acceptJSON, cachePolicy: cachePolicy)
        case .getContent(let username, let slug):
            return .init(method: .get, path: "contents/\(username)/\(slug)", headers: acceptJSON, cachePolicy: cachePolicy)
        case .createContent(let body):
            return .init(method: .post, path: "contents", headers: acceptJSON,
                         body: try .json(body, using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .updateContent(let username, let slug, let body):
            return .init(method: .patch, path: "contents/\(username)/\(slug)", headers: acceptJSON,
                         body: try .json(body, using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .deleteContent(let username, let slug, let mode):
            return .init(method: .delete, path: "contents/\(username)/\(slug)", headers: acceptJSON,
                         body: try .json(["mode": mode.rawValue], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .children(let username, let slug):
            return .init(method: .get, path: "contents/\(username)/\(slug)/children", headers: acceptJSON, cachePolicy: cachePolicy)
        case .parent(let username, let slug):
            return .init(method: .get, path: "contents/\(username)/\(slug)/parent", headers: acceptJSON, cachePolicy: cachePolicy)
        case .root(let username, let slug):
            return .init(method: .get, path: "contents/\(username)/\(slug)/root", headers: acceptJSON, cachePolicy: cachePolicy)
        case .thumbnail(let username, let slug):
            return .init(method: .get, path: "contents/\(username)/\(slug)/thumbnail",
                         headers: ["Accept": "image/png"], cachePolicy: cachePolicy)
        case .vote(let username, let slug, let transaction):
            return .init(method: .post, path: "contents/\(username)/\(slug)/tabcoins", headers: acceptJSON,
                         body: try .json(["transaction_type": transaction.rawValue], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)

        // lifecycle
        case .activate(let tokenId):
            return .init(method: .patch, path: "activation", headers: acceptJSON,
                         body: try .json(["token_id": tokenId.uuidString], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .confirmEmail(let tokenId):
            return .init(method: .patch, path: "email-confirmation", headers: acceptJSON,
                         body: try .json(["token_id": tokenId.uuidString], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .requestRecovery(let email):
            return .init(method: .post, path: "recovery", headers: acceptJSON,
                         body: try .json(["email": email], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)
        case .resetPassword(let tokenId, let password):
            return .init(method: .patch, path: "recovery", headers: acceptJSON,
                         body: try .json(["token_id": tokenId.uuidString, "password": password], using: TablyJSONCodec.encoder),
                         cachePolicy: cachePolicy)

        // ads / health / analytics
        case .sponsored:
            return .init(method: .get, path: "sponsored-beta", headers: acceptJSON, cachePolicy: cachePolicy)
        case .status:
            return .init(method: .get, path: "status", headers: acceptJSON, cachePolicy: cachePolicy)
        case .analytics(let resource):
            return .init(method: .get, path: "analytics/\(resource.rawValue)", headers: acceptJSON, cachePolicy: cachePolicy)

        // misc
        case .rss:
            return .init(method: .get, path: "contents/rss", headers: ["Accept": "text/xml"], cachePolicy: cachePolicy)
        case .swr:
            return .init(method: .get, path: "swr", headers: acceptJSON, cachePolicy: cachePolicy)
        }
    }

    private var acceptJSON: [String: String] { ["Accept": "application/json"] }
}

private extension ListContentsQuery {
    /// `page`, `per_page`, `strategy`, optional `with_root` / `with_children`.
    var queryItems: [URLQueryItem] {
        var items: [URLQueryItem] = [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "per_page", value: String(perPage)),
            URLQueryItem(name: "strategy", value: strategy.rawValue),
        ]
        if let withRoot { items.append(URLQueryItem(name: "with_root", value: String(withRoot))) }
        if let withChildren { items.append(URLQueryItem(name: "with_children", value: String(withChildren))) }
        return items
    }
}