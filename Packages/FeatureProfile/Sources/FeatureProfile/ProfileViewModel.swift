import Foundation
import Observation
import TablyDomain

/// The profile's `@MainActor @Observable` view-model — the only writer to
/// ``ProfileState``, always through ``ProfileReducer``. IO is delegated to the
/// two use-cases; the view-model is the orchestrator that dispatches intent
/// actions, awaits the use-case result, and dispatches the result action.
///
/// `@Observable` (not `ObservableObject`) — the modern Swift Observation macro,
/// compatible with Cosmos and SwiftUI `.task`/`refreshable` without
/// `@StateObject`.
@MainActor
@Observable
public final class ProfileViewModel {
    public private(set) var state = ProfileState()

    private let load: LoadProfileUseCase
    private let update: UpdateProfileUseCase

    public init(users: any UserService) {
        self.load = LoadProfileUseCase(users: users)
        self.update = UpdateProfileUseCase(users: users)
    }

    // MARK: Intent entry points (called from the view's `.task` / gestures)

    /// Load the authenticated user's own profile (`GET /user`).
    public func loadSelf() async {
        ProfileReducer.reduce(&state, .loadSelf)
        ProfileReducer.reduce(&state, await load.loadSelf())
    }

    /// Load a public profile (`GET /users/[username]`).
    public func loadPublic(username: String) async {
        ProfileReducer.reduce(&state, .loadPublic(username: username))
        ProfileReducer.reduce(&state, await load.loadPublic(username: username))
    }

    /// Begin editing — seeds ``ProfileState/editBuffer`` from the loaded user.
    public func beginEdit() {
        ProfileReducer.reduce(&state, .beginEdit)
    }

    /// Reflect an edit-buffer change from the form.
    public func editChanged(_ buffer: UpdateUserBody) {
        ProfileReducer.reduce(&state, .editChanged(buffer))
    }

    /// Persist the edit buffer (`PATCH /users/[username]`).
    public func save() async {
        guard let username = state.user?.username else { return }
        ProfileReducer.reduce(&state, .save(username: username))
        ProfileReducer.reduce(&state, await update.execute(body: state.editBuffer, username: username))
    }

    /// Dismiss the error banner.
    public func clearError() {
        ProfileReducer.reduce(&state, .clearError)
    }
}