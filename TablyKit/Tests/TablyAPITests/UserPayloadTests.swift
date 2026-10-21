import Foundation
import TablyAPI
import Testing

struct UserPayloadTests {
    private func send<Value>(
        _ endpoint: Endpoint<Value>, fixture: String, status: Int = 200,
        headers: [String: String] = [:]
    ) async throws -> TabNewsResponse<Value> {
        let transport = try StubTransport(status: status, headers: headers, fixture: fixture)
        return try await TabNewsClient(transport: transport).send(endpoint)
    }

    @Test func loggingInReturnsTheTokenAndTheCookie() async throws {
        let token = String(repeating: "ab", count: 48)
        let cookie = "session_id=\(token); Max-Age=2592000; Path=/; HttpOnly; SameSite=Lax; Secure"
        let response = try await send(
            try TabNewsRoutes.createSession(email: "a@b.com", password: "segredo123"),
            fixture: "session-created", status: 201, headers: ["Set-Cookie": cookie])
        #expect(response.value.token?.count == 96)
        #expect(response.value.expiresAt != nil)
        guard case .set(let value, _) = response.session else {
            Issue.record(
                "Expected a new session cookie, got \(String(describing: response.session))")
            return
        }
        #expect(value == token)
    }

    @Test func loggingOutClearsTheCookieAndHasNoToken() async throws {
        let cookie = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly; SameSite=Lax; Secure"
        let response = try await send(
            TabNewsRoutes.deleteSession(), fixture: "session-deleted",
            headers: ["Set-Cookie": cookie])
        #expect(response.value.token == nil)
        #expect(response.session == .cleared)
    }

    @Test func theCurrentUserHasEmailNotificationsAndBalance() async throws {
        let user = try await send(TabNewsRoutes.currentUser(), fixture: "user-self").value
        #expect(user.username == "rafaelescaleira")
        #expect(user.email == "rafael@exemplo.com.br")
        #expect(user.notifications == true)
        #expect(user.tabcoins == 120)
        #expect(user.tabcash == 34)
        #expect(user.features?.contains(.createRootContent) == true)
        #expect(user.features?.contains(.unknown) == false)
    }

    @Test func aPublicProfileHasNoEmailAndKeepsUnknownFeatures() async throws {
        let user = try await send(TabNewsRoutes.user(username: "devfulano"), fixture: "user-public")
            .value
        #expect(user.email == nil)
        #expect(user.notifications == nil)
        #expect(user.description == "")
        #expect(user.features?.last == .unknown)
        #expect(user.features?.count == 5)
    }

    @Test func aNewSignupOnlyReadsItsActivationToken() async throws {
        let user = try await send(
            try TabNewsRoutes.createUser(
                username: "novousuario", email: "n@b.com", password: "segredo123"),
            fixture: "user-created", status: 201
        ).value
        #expect(user.features == [.readActivationToken])
        #expect(user.tabcoins == 0)
    }

    @Test func anActivationTokenHasItsIdAndUse() async throws {
        let token = try await send(
            try TabNewsRoutes.activate(tokenId: "tok"), fixture: "token-activation"
        )
        .value
        #expect(token.id == "a5000000-0000-4000-8000-000000000001")
        #expect(token.used == true)
    }

    @Test func aRecoveryTokenNeverHasAnId() async throws {
        let token = try await send(
            try TabNewsRoutes.requestRecovery(.email("a@b.com")), fixture: "token-recovery",
            status: 201
        ).value
        #expect(token.id == nil)
        #expect(token.used == false)
        #expect(token.expiresAt != nil)
    }
}
