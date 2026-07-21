import Foundation
import TablyDomain

/// UDF actions dispatched to ``AuthReducer``. Intent actions (`login`,
/// `register`, `fieldsChanged`, `clearError`) are triggered by the view-model;
/// result actions (`sessionCreated`, `userCreated`, `failed`) are produced by
/// the use-cases after the domain service call resolves.
public enum AuthAction: Sendable {
    // Intent
    /// User tapped "Entrar" — begin a login submission.
    case login
    /// User tapped "Criar conta" — begin a registration submission.
    case register
    /// A form field changed (email/password/username). Empty strings keep the
    /// associated field untouched; `nil`-able via the triple rather than three
    /// separate cases so the view-model can batch a single dispatch.
    case fieldsChanged(email: String?, password: String?, username: String?)
    /// Dismiss the error banner.
    case clearError
    // Result
    /// `LoginUseCase` succeeded — a session was created.
    case sessionCreated(Session)
    /// `RegisterUseCase` succeeded — a user was created.
    case userCreated(User)
    /// The use-case failed — record the error and drop to `.failed`.
    case failed(NebulaError)
}