import Testing
import Foundation
import TablyDomain
@testable import FeatureAuth

@Suite("AuthReducer")
struct AuthReducerTests {

    // MARK: - Fixtures

    private static func session() -> Session {
        Session(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            token: "token",
            expiresAt: Date(timeIntervalSince1970: 2_000_000_000),
            createdAt: Date(timeIntervalSince1970: 1_000_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_000_000_000)
        )
    }

    private static func user() -> User {
        User(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            username: "newuser",
            email: "new@example.com",
            description: "",
            features: [],
            tabcoins: 0,
            tabcash: 0,
            createdAt: Date(timeIntervalSince1970: 1_000_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_000_000_000)
        )
    }

    private static func error(_ message: String) -> NebulaError {
        NebulaError(code: .init(domain: "x", code: 1), kind: .unknown, message: message)
    }

    // MARK: - Intent actions

    @Test("login sets submitting phase and clears the error")
    func loginSetsSubmitting() {
        var state = AuthState()
        state.error = Self.error("old")
        AuthReducer.reduce(&state, .login)
        #expect(state.phase == .submitting)
        #expect(state.error == nil)
    }

    @Test("register sets submitting phase and clears the error")
    func registerSetsSubmitting() {
        var state = AuthState()
        state.error = Self.error("old")
        AuthReducer.reduce(&state, .register)
        #expect(state.phase == .submitting)
        #expect(state.error == nil)
    }

    @Test("fieldsChanged updates only the provided fields")
    func fieldsChangedUpdatesProvidedFields() {
        var state = AuthState()
        state.email = "a@b.com"
        state.password = "pw"
        state.username = "u"
        AuthReducer.reduce(&state, .fieldsChanged(email: nil, password: "newpw", username: "newuser"))
        #expect(state.email == "a@b.com") // unchanged
        #expect(state.password == "newpw")
        #expect(state.username == "newuser")
    }

    @Test("fieldsChanged updates all three fields at once")
    func fieldsChangedUpdatesAll() {
        var state = AuthState()
        AuthReducer.reduce(&state, .fieldsChanged(email: "x@y.com", password: "pw", username: "u"))
        #expect(state.email == "x@y.com")
        #expect(state.password == "pw")
        #expect(state.username == "u")
    }

    @Test("clearError clears the error without changing phase")
    func clearErrorClears() {
        var state = AuthState()
        state.phase = .failed
        state.error = Self.error("boom")
        AuthReducer.reduce(&state, .clearError)
        #expect(state.error == nil)
        #expect(state.phase == .failed) // phase untouched
    }

    // MARK: - Result actions

    @Test("sessionCreated sets loaded and clears the error")
    func sessionCreatedSetsLoaded() {
        var state = AuthState()
        state.phase = .submitting
        state.error = Self.error("old")
        AuthReducer.reduce(&state, .sessionCreated(Self.session()))
        #expect(state.phase == .loaded)
        #expect(state.error == nil)
    }

    @Test("userCreated sets loaded and clears the error")
    func userCreatedSetsLoaded() {
        var state = AuthState()
        state.phase = .submitting
        AuthReducer.reduce(&state, .userCreated(Self.user()))
        #expect(state.phase == .loaded)
        #expect(state.error == nil)
    }

    @Test("failed sets failed phase and records the error")
    func failedSetsFailedAndError() {
        var state = AuthState()
        state.phase = .submitting
        let err = Self.error("bad credentials")
        AuthReducer.reduce(&state, .failed(err))
        #expect(state.phase == .failed)
        #expect(state.error?.message == "bad credentials")
    }
}