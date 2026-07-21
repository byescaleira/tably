import Foundation
import Observation
import TablyDomain

/// The settings screen's `@MainActor @Observable` view-model — the only writer
/// to ``SettingsState``, always through ``SettingsReducer``. IO is delegated to
/// the two use-cases; the view-model is the orchestrator that dispatches intent
/// actions, awaits the use-case result, and dispatches the result action.
///
/// `@Observable` (not `ObservableObject`) — the modern Swift Observation macro,
/// compatible with Cosmos and SwiftUI `.task`/`refreshable` without
/// `@StateObject`.
@MainActor
@Observable
public final class SettingsViewModel {
    public private(set) var state: SettingsState

    private let loadRewardsUseCase: LoadRewardsUseCase
    private let signOutUseCase: SignOutUseCase

    public init(auth: any AuthService, users: any UserService, environment: TablyEnvironment = .production) {
        self.state = SettingsState(environment: environment)
        self.loadRewardsUseCase = LoadRewardsUseCase(users: users)
        self.signOutUseCase = SignOutUseCase(auth: auth)
    }

    // MARK: Intent entry points (called from the view's `.task` / gestures)

    /// Loads the authenticated user's rewards on appear; a no-op if already
    /// loaded/loading.
    public func loadRewards() async {
        guard state.phase == .idle else { return }
        SettingsReducer.reduce(&state, .loadRewards)
        SettingsReducer.reduce(&state, await loadRewardsUseCase.execute())
    }

    /// Switches the selected environment. Synchronous — the actual networking
    /// rebuild happens at the composition root, which observes `state.environment`.
    public func switchEnvironment(_ environment: TablyEnvironment) {
        SettingsReducer.reduce(&state, .switchEnvironment(environment))
    }

    /// Signs the user out.
    public func signOut() async {
        guard state.phase != .signingOut else { return }
        SettingsReducer.reduce(&state, .signOut)
        SettingsReducer.reduce(&state, await signOutUseCase.execute())
    }

    /// Dismiss the error banner.
    public func clearError() {
        SettingsReducer.reduce(&state, .clearError)
    }
}