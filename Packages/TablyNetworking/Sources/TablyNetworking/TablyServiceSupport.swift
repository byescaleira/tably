import Foundation
import Nebula
import TablyDomain

// MARK: - Typed-throw service helpers
//
// The interceptor chain (`NebulaInterceptedClient.send`) declares an untyped
// `throws`, even though it only ever throws `NebulaError`. These helpers bridge
// that untyped seam into the domain protocols' `throws(NebulaError)` and
// centralize status-checking + decode, so each service stays one line per op.

func sendChecked(
    _ client: any NebulaHTTPClient,
    _ endpoint: TablyEndpoint
) async throws(NebulaError) -> NebulaHTTPResponse {
    do {
        return try await client.send(endpoint)
    } catch let error as NebulaError {
        throw error
    } catch {
        throw TabNewsError.wrap(error, domain: TabNewsErrorDomain.unexpected, kind: .unknown)
    }
}

func decodeOrThrow<T: Decodable>(
    _ client: any NebulaHTTPClient,
    _ response: NebulaHTTPResponse,
    as type: T.Type
) throws(NebulaError) -> T {
    guard (200..<300).contains(response.statusCode) else {
        throw mapTabNewsError(response: response)
    }
    do {
        return try response.decode(type, using: client.decoder)
    } catch let error as NebulaError {
        throw error
    } catch {
        throw TabNewsError.wrap(error, domain: TabNewsErrorDomain.decoding, kind: .decoding)
    }
}

func ensureSuccess(_ response: NebulaHTTPResponse) throws(NebulaError) {
    guard (200..<300).contains(response.statusCode) else {
        throw mapTabNewsError(response: response)
    }
}

/// Send + decode a successful JSON body as `T`.
func request<T: Decodable>(
    _ client: any NebulaHTTPClient,
    _ endpoint: TablyEndpoint,
    as type: T.Type
) async throws(NebulaError) -> T {
    let response = try await sendChecked(client, endpoint)
    return try decodeOrThrow(client, response, as: type)
}

/// Send + ensure 2xx, discarding the body.
func requestVoid(
    _ client: any NebulaHTTPClient,
    _ endpoint: TablyEndpoint
) async throws(NebulaError) {
    let response = try await sendChecked(client, endpoint)
    try ensureSuccess(response)
}