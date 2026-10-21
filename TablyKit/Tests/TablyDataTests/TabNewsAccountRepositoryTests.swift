import Foundation
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct TabNewsAccountRepositoryTests {
    private let cookie = "session_id=fresh; Max-Age=2592000; Path=/; HttpOnly; SameSite=Lax"

    private func account(
        _ transport: ScriptedTransport, token: String? = nil
    ) -> (TabNewsAccountRepository, SessionStore) {
        let session = SessionStore(
            credentials: MemoryCredentialStore(
                token.map { StoredSession(token: $0, expiresAt: nil) }))
        let gateway = TabNewsGateway(client: TabNewsClient(transport: transport), session: session)
        return (TabNewsAccountRepository(gateway: gateway, session: session), session)
    }

    @Test func noTokenMeansNoAccountAndNoRequest() async throws {
        let transport = ScriptedTransport()
        #expect(try await account(transport).0.currentAccount() == nil)
        #expect(await transport.requests.isEmpty)
    }

    @Test func signingInKeepsTheCookieAndReadsTheAccount() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/sessions": try .fixture(
                "session-created", status: 201, headers: ["Set-Cookie": cookie]),
            "GET /api/v1/user": try .fixture("user-self"),
        ])
        let (repository, session) = account(transport)
        let signedIn = try await repository.signIn(
            email: "rafael@exemplo.com.br", password: "segredo123")
        #expect(signedIn.person.username == "rafaelescaleira")
        #expect(signedIn.can(.post))
        #expect(await session.token() == "fresh")
        let requests = await transport.requests
        #expect(requests.last?.value(forHTTPHeaderField: "Cookie") == "session_id=fresh")
    }

    @Test func signingInWithoutACookieUsesTheReturnedToken() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/sessions": try .fixture("session-created", status: 201),
            "GET /api/v1/user": try .fixture("user-self"),
        ])
        let (repository, session) = account(transport)
        _ = try await repository.signIn(email: "a@b.com", password: "segredo123")
        #expect(await session.token()?.count == 96)
    }

    @Test func aFailedAccountReadUndoesTheSignIn() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/sessions": try .fixture(
                "session-created", status: 201, headers: ["Set-Cookie": cookie]),
            "GET /api/v1/user": .json("", status: 502),
        ])
        let (repository, session) = account(transport)
        await #expect(throws: TablyError.serverUnavailable) {
            try await repository.signIn(email: "a@b.com", password: "segredo123")
        }
        #expect(await session.state == .signedOut)
    }

    @Test func aWrongPasswordKeepsItSignedOut() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/sessions": try .fixture("error-login-mismatch", status: 401)
        ])
        let (repository, session) = account(transport)
        await #expect(throws: TablyError.invalidCredentials) {
            try await repository.signIn(email: "a@b.com", password: "errada123")
        }
        #expect(await session.state == .signedOut)
    }

    @Test func anExpiredSessionMeansNoAccount() async throws {
        let cleared = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly"
        let transport = ScriptedTransport([
            "GET /api/v1/user": try .fixture(
                "error-unauthorized", status: 401, headers: ["Set-Cookie": cleared])
        ])
        let (repository, session) = account(transport, token: "old")
        #expect(try await repository.currentAccount() == nil)
        #expect(await session.state == .signedOut)
    }

    @Test func signingOutEndsTheSessionHereAndOnTheServer() async throws {
        let cleared = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly"
        let transport = ScriptedTransport([
            "DELETE /api/v1/sessions": try .fixture(
                "session-deleted", headers: ["Set-Cookie": cleared])
        ])
        let (repository, session) = account(transport, token: "abc")
        try await repository.signOut()
        #expect(await session.state == .signedOut)
        #expect(
            await transport.requests.first?.value(forHTTPHeaderField: "Cookie") == "session_id=abc")
    }

    @Test func signingOutOfflineStillSignsOutHere() async throws {
        let (repository, session) = account(
            ScriptedTransport(failure: URLError(.notConnectedToInternet)), token: "abc")
        try await repository.signOut()
        #expect(await session.state == .signedOut)
    }

    @Test func resettingThePasswordEndsTheLocalSession() async throws {
        let transport = ScriptedTransport(["PATCH /api/v1/recovery": try .fixture("token-recovery")]
        )
        let (repository, session) = account(transport, token: "abc")
        try await repository.resetPassword(token: "tok", password: "nova12345")
        #expect(await session.state == .signedOut)
    }

    @Test func editsTheProfileOfTheCurrentAccount() async throws {
        let transport = ScriptedTransport([
            "GET /api/v1/user": try .fixture("user-self"),
            "PATCH /api/v1/users/rafaelescaleira": try .fixture("user-self"),
        ])
        let (repository, _) = account(transport, token: "abc")
        _ = try await repository.updateProfile(
            ProfileChanges(bio: "Novo texto", notifications: false))
        let patch = try #require(await transport.requests.last)
        #expect(patch.httpMethod == "PATCH")
        let body = String(decoding: try #require(patch.httpBody), as: UTF8.self)
        #expect(body == #"{"description":"Novo texto","notifications":false}"#)
    }

    @Test func signsUpActivatesAndRecoversThroughTheirRoutes() async throws {
        let transport = ScriptedTransport([
            "POST /api/v1/users": try .fixture("user-created", status: 201),
            "PATCH /api/v1/activation": try .fixture("token-activation"),
            "PATCH /api/v1/email-confirmation": try .fixture("token-activation"),
            "POST /api/v1/recovery": try .fixture("token-recovery", status: 201),
        ])
        let (repository, _) = account(transport)
        try await repository.signUp(username: "novo", email: "n@b.com", password: "segredo123")
        try await repository.activate(token: "t1")
        try await repository.confirmEmail(token: "t2")
        try await repository.requestPasswordReset(email: "n@b.com")
        let paths = await transport.requests.compactMap { $0.url?.path() }
        #expect(
            paths == [
                "/api/v1/users", "/api/v1/activation", "/api/v1/email-confirmation",
                "/api/v1/recovery",
            ])
    }
}
