import Testing
import Foundation
import TablyDomain
@testable import FeatureSettings

@Suite("SettingsReducer", .serialized)
struct SettingsReducerTests {

    // MARK: - Fixtures

    private static func user(tabcoins: Int = 42, tabcash: Int = 7) -> User {
        User(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            username: "rafael",
            email: "rafael@example.com",
            description: "fixture",
            notifications: true,
            features: [],
            tabcoins: tabcoins,
            tabcash: tabcash,
            createdAt: Date(timeIntervalSince1970: 1_753_016_091),
            updatedAt: Date(timeIntervalSince1970: 1_753_016_500)
        )
    }

    private static func error(_ message: String) -> NebulaError {
        NebulaError(code: .init(domain: "x", code: 1), kind: .unknown, message: message)
    }

    // MARK: - Intent actions

    @Test("loadRewards sets loading phase and clears the error")
    func loadRewardsSetsLoading() {
        var state = SettingsState()
        state.error = Self.error("old")
        SettingsReducer.reduce(&state, .loadRewards)
        #expect(state.phase == .loading)
        #expect(state.error == nil)
    }

    @Test("switchEnvironment updates the environment")
    func switchEnvironmentUpdates() {
        var state = SettingsState(environment: .production)
        SettingsReducer.reduce(&state, .switchEnvironment(.local))
        #expect(state.environment == .local)
        // Phase is untouched by a pure environment switch.
        #expect(state.phase == .idle)
    }

    @Test("signOut sets signingOut phase and clears the error")
    func signOutSetsSigningOut() {
        var state = SettingsState()
        state.phase = .loaded
        state.error = Self.error("old")
        SettingsReducer.reduce(&state, .signOut)
        #expect(state.phase == .signingOut)
        #expect(state.error == nil)
    }

    // MARK: - Result actions

    @Test("rewardsLoaded sets the user and moves to loaded")
    func rewardsLoadedSetsUserAndLoaded() {
        var state = SettingsState()
        state.phase = .loading
        let user = Self.user(tabcoins: 99, tabcash: 3)
        SettingsReducer.reduce(&state, .rewardsLoaded(user))
        #expect(state.phase == .loaded)
        #expect(state.user?.tabcoins == 99)
        #expect(state.user?.tabcash == 3)
        #expect(state.error == nil)
    }

    @Test("signedOut clears the user and returns to idle")
    func signedOutClearsUser() {
        var state = SettingsState()
        state.phase = .signingOut
        state.user = Self.user()
        SettingsReducer.reduce(&state, .signedOut)
        #expect(state.phase == .idle)
        #expect(state.user == nil)
        #expect(state.error == nil)
    }

    @Test("failed with no user drops to .failed")
    func failedNoUserDropsToFailed() {
        var state = SettingsState()
        state.phase = .loading
        let err = Self.error("boom")
        SettingsReducer.reduce(&state, .failed(err))
        #expect(state.phase == .failed)
        #expect(state.error?.message == "boom")
    }

    @Test("failed with an existing user keeps rewards visible and records the error")
    func failedKeepsUser() {
        var state = SettingsState()
        state.phase = .signingOut
        state.user = Self.user()
        let err = Self.error("boom")
        SettingsReducer.reduce(&state, .failed(err))
        #expect(state.phase == .loaded) // rewards stay
        #expect(state.user != nil)
        #expect(state.error?.message == "boom")
    }

    @Test("clearError removes the error without touching the phase")
    func clearErrorRemovesError() {
        var state = SettingsState()
        state.phase = .loaded
        state.error = Self.error("old")
        SettingsReducer.reduce(&state, .clearError)
        #expect(state.error == nil)
        #expect(state.phase == .loaded)
    }
}