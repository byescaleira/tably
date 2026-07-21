import Foundation
import TablyDomain

/// The pure auth reducer — a single function from `(state, action) -> state`.
/// No IO, no actor hops, no Nebula primitives beyond ``NebulaError``; fully
/// testable. The view-model is the only caller in production.
public enum AuthReducer {
    /// Mutates `state` for `action`. In-out keeps the value-type semantics
    /// explicit (the view-model reassigns `state` after the call).
    public static func reduce(_ state: inout AuthState, _ action: AuthAction) {
        switch action {
        case .login, .register:
            // Either submission flips to `.submitting` and clears any prior
            // error so the banner dismisses as the request goes out.
            state.phase = .submitting
            state.error = nil

        case .fieldsChanged(let email, let password, let username):
            if let email { state.email = email }
            if let password { state.password = password }
            if let username { state.username = username }

        case .sessionCreated:
            state.phase = .loaded
            state.error = nil

        case .userCreated:
            state.phase = .loaded
            state.error = nil

        case .failed(let error):
            state.phase = .failed
            state.error = error

        case .clearError:
            state.error = nil
        }
    }
}