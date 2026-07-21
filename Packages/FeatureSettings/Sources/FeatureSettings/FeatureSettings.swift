import Foundation
import TablyDomain

/// The settings feature's composition surface — what the app's `AppContainer`
/// wires up. Holds the single ``SettingsViewModel`` and the SwiftUI root
/// (``SettingsView`` lives in `UI/` and is wired here).
///
/// The feature depends only on ``AuthService`` and ``UserService`` (TablyDomain
/// protocols); it never names `Nebula`, `URLSession`, or `TablyNetworking`. The
/// app injects concrete Nebula-backed services at the composition root. The
/// `environment` is the feature's initial view of the selected
/// ``TablyEnvironment``; switching it only updates local state — the composition
/// root observes the change and rebuilds the networking stack.
@MainActor
public struct SettingsFeature {
    public let viewModel: SettingsViewModel

    /// Creates the settings feature from its domain dependencies.
    public init(auth: any AuthService, users: any UserService, environment: TablyEnvironment = .production) {
        self.viewModel = SettingsViewModel(auth: auth, users: users, environment: environment)
    }
}