import Foundation
import TablyAPI
import TablyDomain

struct TabNewsGateway: Sendable {
    let client: TabNewsClient
    let session: any SessionAccess

    func read<Value>(_ endpoint: @autoclosure () throws -> Endpoint<Value>) async throws
        -> TabNewsResponse<Value>
    {
        try await send(endpoint, writing: false)
    }

    func write<Value>(_ endpoint: @autoclosure () throws -> Endpoint<Value>) async throws
        -> TabNewsResponse<Value>
    {
        try await send(endpoint, writing: true)
    }

    private func send<Value>(_ endpoint: () throws -> Endpoint<Value>, writing: Bool)
        async throws -> TabNewsResponse<Value>
    {
        let token = await session.token()
        do {
            let response = try await client.send(try endpoint(), session: token)
            if let cookie = response.session { await session.apply(cookie) }
            return response
        } catch TabNewsError.sessionExpired(let problem) {
            await session.expire(token: token)
            throw TabNewsFailure.map(TabNewsError.sessionExpired(problem), writing: writing)
        } catch {
            throw TabNewsFailure.map(error, writing: writing)
        }
    }
}
