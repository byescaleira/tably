import Foundation
import TablyAPI
import Testing

struct UserRoutesTests {
    private let client = TabNewsClient(transport: StubTransport())
    private let base = "https://www.tabnews.com.br/api/v1"

    private func request<Value>(_ endpoint: Endpoint<Value>, session: String? = nil) throws
        -> URLRequest
    {
        try client.request(for: endpoint, session: session)
    }

    private func body(_ request: URLRequest) throws -> String {
        String(decoding: try #require(request.httpBody), as: UTF8.self)
    }

    @Test func logsInWithEmailAndPasswordAsJSON() throws {
        let request = try request(
            try TabNewsRoutes.createSession(email: "a@b.com", password: "segredo123"))
        #expect(request.url?.absoluteString == "\(base)/sessions")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
        #expect(try body(request) == #"{"email":"a@b.com","password":"segredo123"}"#)
    }

    @Test func logsOutWithTheSessionAndNoBody() throws {
        let request = try request(TabNewsRoutes.deleteSession(), session: "token")
        #expect(request.url?.absoluteString == "\(base)/sessions")
        #expect(request.httpMethod == "DELETE")
        #expect(request.httpBody == nil)
        #expect(request.value(forHTTPHeaderField: "Content-Type") == nil)
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=token")
    }

    @Test func readsTheCurrentUserFromTheSingularPath() throws {
        let request = try request(TabNewsRoutes.currentUser(), session: "token")
        #expect(request.url?.absoluteString == "\(base)/user")
        #expect(request.httpMethod == "GET")
    }

    @Test func signsUpWithUsernameEmailAndPassword() throws {
        let request = try request(
            try TabNewsRoutes.createUser(username: "novo", email: "n@b.com", password: "segredo123")
        )
        #expect(request.url?.absoluteString == "\(base)/users")
        #expect(request.httpMethod == "POST")
        #expect(
            try body(request) == #"{"email":"n@b.com","password":"segredo123","username":"novo"}"#)
    }

    @Test func readsAPublicProfile() throws {
        let request = try request(TabNewsRoutes.user(username: "devfulano"))
        #expect(request.url?.absoluteString == "\(base)/users/devfulano")
        #expect(request.httpMethod == "GET")
    }

    @Test func editsOnlyTheChangedProfileFields() throws {
        let request = try request(
            try TabNewsRoutes.updateUser(
                username: "rafaelescaleira",
                UserUpdateBody(description: "Novo texto", notifications: false)),
            session: "token")
        #expect(request.url?.absoluteString == "\(base)/users/rafaelescaleira")
        #expect(request.httpMethod == "PATCH")
        #expect(try body(request) == #"{"description":"Novo texto","notifications":false}"#)
    }

    @Test func refusesAnEmptyProfileEdit() {
        #expect(throws: TabNewsError.invalidRequest) {
            try TabNewsRoutes.updateUser(username: "user", UserUpdateBody())
        }
    }

    @Test func activatesAndConfirmsWithTheTokenId() throws {
        let activation = try request(try TabNewsRoutes.activate(tokenId: "tok"))
        #expect(activation.url?.absoluteString == "\(base)/activation")
        #expect(activation.httpMethod == "PATCH")
        #expect(try body(activation) == #"{"token_id":"tok"}"#)
        let confirmation = try request(try TabNewsRoutes.confirmEmail(tokenId: "tok"))
        #expect(confirmation.url?.absoluteString == "\(base)/email-confirmation")
        #expect(confirmation.httpMethod == "PATCH")
        #expect(try body(confirmation) == #"{"token_id":"tok"}"#)
    }

    @Test(arguments: [
        (RecoveryTarget.email("a@b.com"), #"{"email":"a@b.com"}"#),
        (RecoveryTarget.username("devfulano"), #"{"username":"devfulano"}"#),
    ])
    func asksForRecoveryByEmailOrUsername(target: RecoveryTarget, expected: String) throws {
        let request = try request(try TabNewsRoutes.requestRecovery(target))
        #expect(request.url?.absoluteString == "\(base)/recovery")
        #expect(request.httpMethod == "POST")
        #expect(try body(request) == expected)
    }

    @Test func resetsThePasswordWithTheToken() throws {
        let request = try request(
            try TabNewsRoutes.resetPassword(tokenId: "tok", password: "nova12345"))
        #expect(request.url?.absoluteString == "\(base)/recovery")
        #expect(request.httpMethod == "PATCH")
        #expect(try body(request) == #"{"password":"nova12345","token_id":"tok"}"#)
    }
}
