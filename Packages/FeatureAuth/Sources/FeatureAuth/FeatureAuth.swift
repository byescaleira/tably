import Foundation
import TablyDomain

/// The auth feature's composition surface — what the app's `AppContainer`
/// wires up. Holds the single ``AuthViewModel`` and the SwiftUI root
/// (``AuthView`` lives in `UI/` and is wired here).
///
/// The feature depends only on ``AuthService`` and ``UserService`` (TablyDomain
/// protocols); it never names `Nebula`, `URLSession`, or `TablyNetworking`.
/// The app injects concrete Nebula-backed services at the composition root.
@MainActor
public struct AuthFeature {
    public let viewModel: AuthViewModel

    /// Creates the auth feature from its domain dependencies.
    public init(auth: any AuthService, users: any UserService) {
        self.viewModel = AuthViewModel(auth: auth, users: users)
    }
}