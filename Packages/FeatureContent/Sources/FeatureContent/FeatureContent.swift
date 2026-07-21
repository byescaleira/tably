import Foundation
import TablyDomain

/// The content detail feature's composition surface — what the app's
/// `AppContainer` wires up. Holds the single ``ContentViewModel`` and the SwiftUI
/// root (``ContentView``/``ComposeView`` live in `UI/` and are wired here).
///
/// The feature depends only on `TablyDomain` protocols
/// (``ContentService``/``ContentTreeService``/``TabCoinService``); it never names
/// `Nebula`, `URLSession`, or `TablyNetworking`. The app injects concrete
/// Nebula-backed services at the composition root.
@MainActor
public struct ContentFeature {
    public let viewModel: ContentViewModel

    /// Creates the content detail feature from its domain dependencies.
    public init(contents: any ContentService, tree: any ContentTreeService, tabcoins: any TabCoinService) {
        self.viewModel = ContentViewModel(contents: contents, tree: tree, tabcoins: tabcoins)
    }
}