import SwiftUI
import Cosmos
import TablyDomain

/// The app entry point. Builds the ``AppContainer`` from the `Info.plist`
/// environment and hosts the root ``ContentView`` with the Cosmos design system
/// injected (configuration + theme via environment values — the root injection
/// pattern Cosmos atoms read through `@Environment(\.cosmosConfiguration)` /
/// `@Environment(\.cosmosTheme)`).
@MainActor
@main
struct TablyApp: App {
    @State private var container: AppContainer?
    @State private var bootstrapError: String?

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView(container: container)
                    .environment(\.cosmosConfiguration, .default)
                    .environment(\.cosmosTheme, .default)
            } else if let bootstrapError {
                ContentUnavailableView(
                    "Não foi possível iniciar",
                    systemImage: "exclamationmark.triangle",
                    description: Text(bootstrapError)
                )
            } else {
                ProgressView()
                    .task { bootstrap() }
            }
        }
    }

    private func bootstrap() {
        do {
            container = try AppContainer.fromInfoPlist()
        } catch let error {
            bootstrapError = error.message
        }
    }
}