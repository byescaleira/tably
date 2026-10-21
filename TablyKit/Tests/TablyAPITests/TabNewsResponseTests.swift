import Foundation
import TablyAPI
import Testing

struct TabNewsResponseTests {
    private func send(_ transport: StubTransport) async throws -> TabNewsResponse<Probe> {
        try await TabNewsClient(transport: transport).send(Endpoint<Probe>(.get, ["probe"]))
    }

    @Test func decodesSnakeCaseKeysAndBothDateFormats() async throws {
        let response = try await send(try StubTransport(fixture: "probe"))
        #expect(response.status == 200)
        #expect(response.value.ownerUsername == "filipedeschamps")
        #expect(response.value.childrenDeepCount == 4)
        let created = try #require(response.value.createdAt)
        #expect(abs(created.timeIntervalSince1970 - 1_792_450_247.123) < 0.001)
        let updated = try #require(response.value.updatedAt)
        #expect(updated.timeIntervalSince1970 == 1_792_450_247)
    }

    @Test func missingFieldsDecodeAsNil() async throws {
        let response = try await send(StubTransport(json: "{}"))
        #expect(response.value.ownerUsername == nil)
        #expect(response.value.createdAt == nil)
    }

    @Test func turnsTheErrorEnvelopeIntoAServerError() async throws {
        let transport = try StubTransport(status: 400, fixture: "error-validation")
        let error = await #expect(throws: TabNewsError.self) { try await send(transport) }
        #expect(error?.status == 400)
        #expect(error?.problem?.name == "ValidationError")
        #expect(error?.problem?.key == "slug")
        #expect(error?.problem?.type == "string.min")
        #expect(error?.problem?.errorLocationCode == "MODEL:VALIDATOR:FINAL_SCHEMA")
        #expect(error?.problem?.statusCode == 400)
        #expect(error?.isSessionExpired == false)
    }

    @Test func flagsTheExpiredSessionWhenTheCookieIsCleared() async throws {
        let cleared = "session_id=invalid; Max-Age=-1; Path=/; HttpOnly; SameSite=Lax; Secure"
        let transport = try StubTransport(
            status: 401, headers: ["Set-Cookie": cleared], fixture: "error-unauthorized")
        let error = await #expect(throws: TabNewsError.self) { try await send(transport) }
        #expect(error?.isSessionExpired == true)
        #expect(error?.status == 401)
        #expect(error?.problem?.message == "Usuário não possui sessão ativa.")
    }

    @Test func aWrongPasswordIsNotAnExpiredSession() async throws {
        let transport = try StubTransport(status: 401, fixture: "error-login-mismatch")
        let error = await #expect(throws: TabNewsError.self) { try await send(transport) }
        #expect(error?.isSessionExpired == false)
        #expect(error?.status == 401)
        #expect(
            error?.problem?.errorLocationCode == "CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH")
    }

    @Test(arguments: ["", "<html>Bad Gateway</html>", "{}"])
    func keepsOnlyTheStatusWithoutAReadableEnvelope(body: String) async throws {
        let transport = StubTransport(status: 502, json: body)
        let error = await #expect(throws: TabNewsError.self) { try await send(transport) }
        #expect(error == .status(502))
    }

    @Test func reportsTheFieldThatFailedToDecode() async throws {
        let transport = StubTransport(json: #"{"children_deep_count": "four"}"#)
        let error = await #expect(throws: TabNewsError.self) { try await send(transport) }
        guard case .decoding(let detail) = error else {
            Issue.record("Expected a decoding error, got \(String(describing: error))")
            return
        }
        #expect(detail.hasPrefix("childrenDeepCount"))
    }

    @Test func rejectsAResponseThatIsNotHTTP() async throws {
        let error = await #expect(throws: TabNewsError.self) {
            try await send(StubTransport(.notHTTP))
        }
        #expect(error == .invalidResponse)
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .timedOut])
    func keepsTheNetworkFailureCode(code: URLError.Code) async throws {
        let error = await #expect(throws: TabNewsError.self) {
            try await send(StubTransport(.failure(URLError(code))))
        }
        #expect(error == .transport(code))
    }

    @Test func anyOtherTransportFailureIsAnInvalidResponse() async throws {
        let error = await #expect(throws: TabNewsError.self) {
            try await send(StubTransport(.failure(CocoaError(.fileReadUnknown))))
        }
        #expect(error == .invalidResponse)
    }

    @Test func turnsACancelledRequestIntoCancellation() async throws {
        await #expect(throws: CancellationError.self) {
            try await send(StubTransport(.failure(URLError(.cancelled))))
        }
    }

    @Test func passesTheRequestToTheTransport() async throws {
        let transport = StubTransport(json: "{}")
        _ = try await TabNewsClient(transport: transport).send(
            Endpoint<Probe>(.get, ["user"]), session: "token")
        let request = try #require(await transport.requests.first)
        #expect(request.value(forHTTPHeaderField: "Cookie") == "session_id=token")
    }

    @Test func returnsRawBytesForRawEndpoints() async throws {
        let transport = StubTransport(json: "<rss/>")
        let response = try await TabNewsClient(transport: transport).send(
            Endpoint<Data>(raw: ["contents", "rss"], accept: "text/xml"))
        #expect(String(decoding: response.value, as: UTF8.self) == "<rss/>")
    }
}
