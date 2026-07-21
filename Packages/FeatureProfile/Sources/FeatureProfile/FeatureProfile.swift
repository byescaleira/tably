import Foundation
import TablyDomain

/// The profile feature's composition surface — what the app's `AppContainer`
/// wires up. Holds the single ``ProfileViewModel`` and the SwiftUI root
/// (``ProfileView``/``ProfileEditView`` live in `UI/` and are wired here).
///
/// The feature depends only on ``UserService`` (a `TablyDomain` protocol); it
/// never names `Nebula`, `URLSession`, or `TablyNetworking`. The app injects a
/// concrete Nebula-backed `UserService` at the composition root.
@MainActor
public struct ProfileFeature {
    public let viewModel: ProfileViewModel

    /// Creates the profile feature from its domain dependency.
    public init(users: any UserService) {
        self.viewModel = ProfileViewModel(users: users)
    }
}