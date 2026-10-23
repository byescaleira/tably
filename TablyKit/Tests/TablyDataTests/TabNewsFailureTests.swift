import Foundation
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct TabNewsFailureTests {
    private func problem(_ fixture: String) async throws -> TabNewsProblem {
        try await Fixture.payload(TabNewsProblem.self, fixture)
    }

    private func mapped(_ error: any Error, writing: Bool = false) -> TablyError? {
        TabNewsFailure.map(error, writing: writing) as? TablyError
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .timedOut, .networkConnectionLost])
    func networkFailuresAreOffline(code: URLError.Code) {
        #expect(mapped(TabNewsError.transport(code)) == .offline)
    }

    @Test func anotherTransportFailureIsGeneric() {
        #expect(mapped(TabNewsError.transport(.secureConnectionFailed)) == .onFetch)
        #expect(mapped(TabNewsError.transport(.secureConnectionFailed), writing: true) == .onSave)
    }

    @Test func anExpiredSessionStaysExpired() {
        #expect(mapped(TabNewsError.sessionExpired(nil)) == .sessionExpired)
    }

    @Test func aWrongPasswordIsInvalidCredentials() async throws {
        let error = TabNewsError.server(
            status: 401, problem: try await problem("error-login-mismatch"))
        #expect(mapped(error, writing: true) == .invalidCredentials)
    }

    @Test func anInactiveAccountIsNotActivated() async throws {
        let error = TabNewsError.server(
            status: 403, problem: try await problem("error-not-activated"))
        #expect(mapped(error, writing: true) == .accountNotActivated)
    }

    @Test(arguments: [
        (403, TablyError.notAllowed), (404, .missingRecord), (429, .tooManyRequests),
        (503, .serverUnavailable),
    ])
    func knownStatusesHaveTheirOwnError(status: Int, expected: TablyError) async throws {
        let error = TabNewsError.server(
            status: status, problem: try await problem("error-unauthorized"))
        #expect(mapped(error) == expected)
    }

    @Test func aValidationShowsTheServerMessage() async throws {
        let error = TabNewsError.server(status: 400, problem: try await problem("error-validation"))
        #expect(
            mapped(error, writing: true) == .rejected("\"slug\" deve conter no mínimo 1 caractere.")
        )
    }

    @Test func aMalformedEmailShowsTheServerMessage() async throws {
        let error = TabNewsError.server(
            status: 400, problem: try await problem("error-email-invalid"))
        #expect(mapped(error, writing: true) == .rejected("\"email\" deve conter um email válido."))
    }

    @Test(arguments: [
        ("error-duplicate-slug", 400, TablyError.titleInUse),
        ("error-negative-earnings", 403, .publishingBlocked),
    ])
    func publishingRefusalsSayWhy(fixture: String, status: Int, expected: TablyError)
        async throws
    {
        let error = TabNewsError.server(status: status, problem: try await problem(fixture))
        #expect(mapped(error, writing: true) == expected)
    }

    @Test func aReservedUsernameIsUnavailable() async throws {
        let error = TabNewsError.server(
            status: 400, problem: try await problem("error-username-reserved"))
        #expect(mapped(error, writing: true) == .usernameUnavailable)
    }

    @Test(arguments: [
        ("error-username-taken", 400, TablyError.usernameUnavailable),
        ("error-token-expired", 404, .linkExpired),
        ("error-email-taken", 400, .emailUnavailable),
    ])
    func accountFormsKnowWhichFieldFailed(fixture: String, status: Int, expected: TablyError)
        async throws
    {
        let error = TabNewsError.server(status: status, problem: try await problem(fixture))
        #expect(mapped(error, writing: true) == expected)
    }

    @Test(arguments: [
        (500, TablyError.serverUnavailable), (502, .serverUnavailable), (400, .onFetch),
    ])
    func aBareStatusIsServerOrGeneric(status: Int, expected: TablyError) {
        #expect(mapped(TabNewsError.status(status)) == expected)
    }

    @Test func cancellationAndAppErrorsPassThrough() {
        #expect(TabNewsFailure.map(CancellationError(), writing: false) is CancellationError)
        #expect(mapped(TablyError.missingRecord) == .missingRecord)
        #expect(mapped(TabNewsError.decoding("x")) == .onFetch)
    }
}
