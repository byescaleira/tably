import Foundation
import TablyDomain

/// The pure profile reducer — a single function from `(state, action) -> state`.
/// No IO, no actor hops, no Nebula primitives beyond ``NebulaError``; fully
/// testable. The view-model is the only caller in production.
public enum ProfileReducer {
    /// Mutates `state` for `action`. In-out keeps the value-type semantics
    /// explicit (the view-model reassigns `state` after the call).
    public static func reduce(_ state: inout ProfileState, _ action: ProfileAction) {
        switch action {
        case .loadSelf, .loadPublic:
            state.phase = .loading
            state.error = nil

        case .loaded(let user, let isSelf):
            state.user = user
            state.isSelf = isSelf
            state.phase = .loaded
            state.error = nil

        case .beginEdit:
            // Seed the edit buffer from the current user so the form starts
            // with the persisted values. A no-op when no user is loaded.
            guard let user = state.user else { return }
            state.editBuffer = UpdateUserBody(
                username: user.username,
                email: user.email,
                password: nil,
                description: user.description,
                notifications: user.notifications
            )

        case .editChanged(let buffer):
            state.editBuffer = buffer

        case .save:
            state.phase = .saving
            state.error = nil

        case .saved(let user):
            state.user = user
            state.isSelf = true // `PATCH /users/[username]` returns the self record.
            state.phase = .loaded
            state.error = nil

        case .failed(let error):
            // A failure while a profile is already shown keeps it visible (the
            // user keeps the last good profile) and records the error for a
            // banner; a failure with no profile drops to `.failed` (full-screen
            // error).
            state.phase = state.user == nil ? .failed : .loaded
            state.error = error

        case .clearError:
            state.error = nil
        }
    }
}