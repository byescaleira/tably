import Foundation
import TablyDomain

/// The feed feature's composition surface — what the app's `AppContainer` wires
/// up. Holds the single ``FeedViewModel`` and the SwiftUI root
/// (``FeedView``/``FeedRow`` live in `UI/` and are wired here).
///
/// The feature depends only on ``ContentService`` (a `TablyDomain` protocol);
/// it never names `Nebula`, `URLSession`, or `TablyNetworking`. The app injects
/// a concrete Nebula-backed `ContentService` at the composition root.
@MainActor
public struct FeedFeature {
    public let viewModel: FeedViewModel

    /// Creates the feed feature from its domain dependency.
    public init(contents: any ContentService) {
        self.viewModel = FeedViewModel(contents: contents)
    }
}