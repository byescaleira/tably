import Foundation
import TablyDomain

/// The auth feature's lifecycle phase. The error itself lives in
/// ``AuthState/error`` (so a failure can keep the form fields the user typed
/// while still surfacing the error), keeping this enum free of associated
/// values and trivially `Equatable`.
public enum AuthPhase: Sendable, Equatable {
    /// Nothing in flight — the user is editing the form.
    case idle
    /// A login or registration request is in flight.
    case submitting
    /// A session/user was created successfully.
    case loaded
    /// The last request failed; see ``AuthState/error``.
    case failed
}

/// The auth feature's pure state — the single source of truth mutated only by
/// ``AuthReducer``. `Sendable` + `Equatable` so it can be diffed in tests and
/// cross actor boundaries (the view-model owns it on the main actor).
public struct AuthState: Sendable, Equatable {
    public var phase: AuthPhase = .idle
    /// Email field shared by login and registration.
    public var email: String = ""
    /// Password field shared by login and registration.
    public var password: String = ""
    /// Username field — registration only.
    public var username: String = ""
    /// The most recent failure; surfaced as a banner by the view. Cleared on a
    /// new submission or explicitly via ``AuthAction/clearError``.
    public var error: NebulaError? = nil

    public init() {}
}