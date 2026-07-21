import Foundation
import TablyDomain

/// The pure settings reducer — a single function from `(state, action) -> state`.
/// No IO, no actor hops, no Nebula primitives beyond ``NebulaError``; fully
/// testable. The view-model is the only caller in production.
public enum SettingsReducer {
    /// Mutates `state` for `action`. In-out keeps the value-type semantics
    /// explicit (the view-model reassigns `state` after the call).
    public static func reduce(_ state: inout SettingsState, _ action: SettingsAction) {
        switch action {
        case .loadRewards:
            state.phase = .loading
            state.error = nil

        case .rewardsLoaded(let user):
            state.user = user
            state.phase = .loaded
            state.error = nil

        case .switchEnvironment(let environment):
            // Pure local state change — the composition root observes the
            // published environment and rebuilds the networking stack.
            state.environment = environment

        case .signOut:
            state.phase = .signingOut
            state.error = nil

        case .signedOut:
            state.user = nil
            state.phase = .idle
            state.error = nil

        case .failed(let error):
            // A failure while rewards are already shown keeps them visible (the
            // user keeps the last good values) and records the error for a
            // banner; a failure with no user drops to `.failed` (full-screen).
            state.phase = state.user == nil ? .failed : .loaded
            state.error = error

        case .clearError:
            state.error = nil
        }
    }
}