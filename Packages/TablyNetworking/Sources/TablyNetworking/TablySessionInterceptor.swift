import Foundation
import Nebula
import TablyDomain

/// Injects `Cookie: session_id=<token>` from `SessionTokenStore` into every
/// outgoing request. TabNews authenticates via an HttpOnly `session_id` cookie
/// (not a bearer token), so Nebula's bearer-oriented `NebulaAuthInterceptor`
/// doesn't fit — this custom `NebulaHTTPInterceptor` is the correct seam.
///
/// `retry` returns `nil` (no interceptor-driven retry); transport-level retry
/// of 5xx/408/transient errors is handled by `NebulaRetry` inside
/// `TablyHTTPClient`.
public struct TablySessionInterceptor: NebulaHTTPInterceptor {
    public let tokenStore: any SessionTokenStore

    public init(tokenStore: any SessionTokenStore) {
        self.tokenStore = tokenStore
    }

    public func adapt(_ endpoint: NebulaHTTPEndpoint) async throws -> NebulaHTTPEndpoint {
        guard let token = try await tokenStore.currentToken() else { return endpoint }
        return CookieEndpoint(base: endpoint, cookie: "session_id=\(token)")
    }

    public func retry(_ error: any Error, for endpoint: NebulaHTTPEndpoint, attempt: Int) async throws -> NebulaHTTPEndpoint? {
        nil
    }
}

/// Wraps an endpoint to add a `Cookie` header without mutating the original
/// endpoint's request shape. Forwards `cachePolicy` to the wrapped endpoint.
struct CookieEndpoint: NebulaHTTPEndpoint {
    let base: NebulaHTTPEndpoint
    let cookie: String

    func urlRequest(against baseURL: URL?) throws -> URLRequest {
        var request = try base.urlRequest(against: baseURL)
        request.setValue(cookie, forHTTPHeaderField: "Cookie")
        return request
    }

    var cachePolicy: NebulaHTTPCachePolicy { base.cachePolicy }
}