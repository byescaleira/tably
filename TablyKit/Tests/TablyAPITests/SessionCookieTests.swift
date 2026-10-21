import Foundation
import TablyAPI
import Testing

struct SessionCookieTests {
    private let now = Date(timeIntervalSince1970: 1_792_450_247)

    private func session(_ headers: [String: String]) async throws -> SessionCookie? {
        let transport = StubTransport(status: 201, headers: headers, json: "{}")
        let client = TabNewsClient(transport: transport, now: { [now] in now })
        return try await client.send(Endpoint<Probe>(.post, ["sessions"])).session
    }

    @Test func readsTheNewSessionToken() async throws {
        let token = String(repeating: "a1", count: 48)
        let cookie = "session_id=\(token); Max-Age=2592000; Path=/; HttpOnly; SameSite=Lax; Secure"
        let session = try #require(try await session(["Set-Cookie": cookie]))
        guard case .set(let value, let expiresAt) = session else {
            Issue.record("Expected a new session, got \(session)")
            return
        }
        #expect(value == token)
        #expect(expiresAt == now.addingTimeInterval(2_592_000))
    }

    @Test func findsTheSessionAmongOtherCookies() async throws {
        let cookies = "theme=dark; Path=/, session_id=abc123; Max-Age=60; Path=/; HttpOnly"
        let session = try await session(["Set-Cookie": cookies])
        #expect(session == .set(token: "abc123", expiresAt: now.addingTimeInterval(60)))
    }

    @Test func readsTheClearedSession() async throws {
        let cookie = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly; SameSite=Lax; Secure"
        #expect(try await session(["Set-Cookie": cookie]) == .cleared)
    }

    @Test func otherCookiesAreNotASession() async throws {
        #expect(try await session(["Set-Cookie": "theme=dark; Path=/"]) == nil)
    }

    @Test func noCookieMeansNoChange() async throws {
        #expect(try await session([:]) == nil)
    }
}
