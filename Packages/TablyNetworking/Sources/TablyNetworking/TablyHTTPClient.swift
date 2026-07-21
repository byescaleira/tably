import Foundation
import Nebula
import TablyDomain

/// The concrete `NebulaHTTPClient` transport for TabNews, built on Nebula
/// primitives (`NebulaHTTPEndpoint`, `NebulaHTTPResponse`, `NebulaRetry`,
/// `NebulaGatewayConfiguration`, `NebulaJSONDecoder`/`Encoder`, `NebulaError`).
///
/// Unlike `NebulaHTTPGateway`, this transport returns the response for **all**
/// status codes in the 2xx–4xx range (so the service layer can decode the
/// TabNews error envelope from 4xx bodies). It only **throws** for transport
/// failures (`URLError`) and retriable HTTP statuses (408 / 5xx), which
/// `NebulaRetry.withPolicy` re-attempts with backoff. 429 is never retried
/// (firewall blocks are definitive).
///
/// `send(_:)` satisfies the untyped `NebulaHTTPClient` requirement;
/// `sendTyped(_:)` is the typed `throws(NebulaError)` entry point used by the
/// Tably services when the interceptor chain is bypassed.
public struct TablyHTTPClient: NebulaHTTPClient, Sendable {
    public let configuration: NebulaGatewayConfiguration
    public let session: URLSession
    public let retryPolicy: NebulaRetryPolicy

    public var decoder: NebulaJSONDecoder { configuration.decoder }
    public var encoder: NebulaJSONEncoder { configuration.encoder }

    public init(
        configuration: NebulaGatewayConfiguration,
        session: URLSession = .shared,
        retryPolicy: NebulaRetryPolicy = .tably
    ) {
        self.configuration = configuration
        self.session = session
        self.retryPolicy = retryPolicy
    }

    // MARK: NebulaHTTPClient

    public func send(_ endpoint: NebulaHTTPEndpoint) async throws -> NebulaHTTPResponse {
        try await sendTyped(endpoint)
    }

    // MARK: Typed entry point

    public func sendTyped(_ endpoint: NebulaHTTPEndpoint) async throws(NebulaError) -> NebulaHTTPResponse {
        let baseRequest: URLRequest
        do {
            baseRequest = try endpoint.urlRequest(against: configuration.endpoint)
        } catch {
            throw TabNewsError.wrap(error, domain: TabNewsErrorDomain.transport, kind: .unknown)
        }

        var request = baseRequest
        // Merge configuration default headers without overriding per-endpoint ones.
        for (key, value) in configuration.headers where request.value(forHTTPHeaderField: key) == nil {
            request.setValue(value, forHTTPHeaderField: key)
        }
        // Respect the endpoint's cache policy at the URLRequest level.
        switch endpoint.cachePolicy {
        case .bypass: request.cachePolicy = .reloadIgnoringLocalCacheData
        default: request.cachePolicy = .useProtocolCachePolicy
        }
        if let timeout = configuration.timeout {
            request.timeoutInterval = TimeInterval(timeout.components.seconds)
        }
        // Freeze the mutated request into an immutable, Sendable value for the
        // retry closure (a `var` cannot be captured by a `@Sendable` closure).
        let finalRequest = request

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await NebulaRetry.withPolicy(retryPolicy) { [session] in
                let (d, r) = try await session.data(for: finalRequest)
                let http = r as? HTTPURLResponse
                let code = http?.statusCode ?? 0
                if TablyRetry.isRetriableStatus(code) {
                    throw retriableHTTPError(statusCode: code)
                }
                return (d, r)
            }
        } catch let error as NebulaError {
            throw error
        } catch {
            throw TabNewsError.wrap(error, domain: TabNewsErrorDomain.transport, kind: .network)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NebulaError(
                code: NebulaError.Code(domain: TabNewsErrorDomain.transport, code: 0),
                kind: .network,
                message: "Resposta não-HTTP recebida do servidor."
            )
        }

        let headers = Dictionary(http.allHeaderFields.map { (String(describing: $0.key), String(describing: $0.value)) },
                                 uniquingKeysWith: { _, last in last })
        return NebulaHTTPResponse(statusCode: http.statusCode, headers: headers, body: data)
    }
}

/// Retry predicate + policy tuned for TabNews.
public enum TablyRetry {
    /// HTTP statuses the transport should retry (408 + 5xx). 429 is excluded —
    /// firewall blocks are definitive and must surface immediately.
    public static let retriableStatuses: Set<Int> = [408, 500, 502, 503, 504]

    public static func isRetriableStatus(_ statusCode: Int) -> Bool {
        retriableStatuses.contains(statusCode)
    }

    /// Predicate for `NebulaRetryPolicy.isRetriable`: retries transient
    /// `URLError`s and TabNews HTTP statuses in `retriableStatuses`.
    public static func isRetriable(_ error: any Error) -> Bool {
        if let nebula = error as? NebulaError {
            if nebula.code.domain == TabNewsErrorDomain.http {
                return isRetriableStatus(nebula.code.code)
            }
            return nebula.kind == .network
        }
        if let url = error as? URLError {
            return [.timedOut, .cannotConnectToHost, .networkConnectionLost,
                    .notConnectedToInternet, .dnsLookupFailed, .cannotFindHost].contains(url.code)
        }
        return false
    }
}

extension NebulaRetryPolicy {
    /// Tably retry policy: 3 attempts, exponential backoff with full jitter,
    /// max 10s, excluding 429.
    public static let tably = NebulaRetryPolicy(
        maxAttempts: 3,
        baseDelay: .milliseconds(200),
        multiplier: 2.0,
        maxDelay: .seconds(10),
        jitter: .full,
        isRetriable: TablyRetry.isRetriable
    )
}