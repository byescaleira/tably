import Foundation
import Observation
import TablyDomain

/// The auth feature's `@MainActor @Observable` view-model — the only writer to
/// ``AuthState``, always through ``AuthReducer``. IO is delegated to the two
/// use-cases; the view-model is the orchestrator that dispatches intent
/// actions, awaits the use-case result, and dispatches the result action.
///
/// `@Observable` (not `ObservableObject`) — the modern Swift Observation macro,
/// compatible with Cosmos and SwiftUI `.task` without `@StateObject`.
@MainActor
@Observable
public final class AuthViewModel {
    public private(set) var state = AuthState()

    private let login: LoginUseCase
    private let register: RegisterUseCase

    public init(auth: any AuthService, users: any UserService) {
        self.login = LoginUseCase(auth: auth)
        self.register = RegisterUseCase(users: users)
    }

    // MARK: Intent entry points (called from the view's gestures)

    /// User tapped "Entrar" — submit the login form.
    public func login() async {
        AuthReducer.reduce(&state, .login)
        AuthReducer.reduce(&state, await login.execute(email: state.email, password: state.password))
    }

    /// User tapped "Criar conta" — submit the registration form.
    public func register() async {
        AuthReducer.reduce(&state, .register)
        AuthReducer.reduce(
            &state,
            await register.execute(email: state.email, password: state.password, username: state.username)
        )
    }

    // MARK: Field setters (drive the reducer's fieldsChanged action)

    public func setEmail(_ email: String) {
        AuthReducer.reduce(&state, .fieldsChanged(email: email, password: nil, username: nil))
    }

    public func setPassword(_ password: String) {
        AuthReducer.reduce(&state, .fieldsChanged(email: nil, password: password, username: nil))
    }

    public func setUsername(_ username: String) {
        AuthReducer.reduce(&state, .fieldsChanged(email: nil, password: nil, username: username))
    }

    /// Dismiss the error banner.
    public func clearError() {
        AuthReducer.reduce(&state, .clearError)
    }
}