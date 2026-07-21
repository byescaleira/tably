import Foundation
import Nebula
import TablyDomain

/// Assembles the Nebula-backed networking stack for a given environment:
/// `TablyHTTPClient` (transport) wrapped with `TablySessionInterceptor`
/// (cookie auth) via `intercepted(by:)`, yielding an `any NebulaHTTPClient`
/// the services use. The app builds this once at composition-root time and
/// injects `client` into each `TabNews*Service`.
public struct TablyNetworkingStack: Sendable {
    public let transport: TablyHTTPClient
    public let sessionInterceptor: TablySessionInterceptor
    public let client: any NebulaHTTPClient

    public init(
        environment: TablyEnvironment,
        sessionStore: any SessionTokenStore,
        session: URLSession = .shared,
        retryPolicy: NebulaRetryPolicy = .tably
    ) {
        let configuration = NebulaGatewayConfiguration(
            endpoint: environment.apiBase,
            headers: ["Accept": "application/json"],
            decoder: TablyJSONCodec.decoder,
            encoder: TablyJSONCodec.encoder,
            timeout: .seconds(30)
        )
        let transport = TablyHTTPClient(configuration: configuration, session: session, retryPolicy: retryPolicy)
        let sessionInterceptor = TablySessionInterceptor(tokenStore: sessionStore)
        self.transport = transport
        self.sessionInterceptor = sessionInterceptor
        self.client = transport.intercepted(by: [sessionInterceptor])
    }
}