import AppShell
import FeatureCore
import FeatureSettings
import FeatureStore
import Observation
import SwiftUI
import TablyData

@main
struct TablyApp: App {
    @State private var settings: SettingsModel
    @State private var bootstrap: TablyBootstrap

    init() {
        TablyAppearance.install()
        let settings = SettingsModel()
        _settings = State(initialValue: settings)
        _bootstrap = State(initialValue: TablyBootstrap())
        #if targetEnvironment(simulator)
            TablyTips.configure(cloudContainer: nil)
        #else
            TablyTips.configure(cloudContainer: "iCloud.tably")
        #endif
    }

    var body: some Scene {
        WindowGroup(id: TablyScene.main) {
            TablyRootView()
                .environment(bootstrap)
                .environment(bootstrap.update)
                .environment(bootstrap.store)
                .featureFlags(bootstrap.flags)
                .tablySettings(settings)
        }
        #if os(macOS)
            .defaultSize(width: 1200, height: 800)
            .windowResizability(.contentMinSize)
        #endif
        #if !os(tvOS)
            .commands { TablyCommands() }
        #endif
        #if os(macOS)
            Settings {
                TablySettingsWindow()
                    .environment(bootstrap.update)
                    .environment(bootstrap.store)
                    .featureFlags(bootstrap.flags)
                    .tablySettings(settings)
            }
        #endif
    }
}

@MainActor @Observable
private final class TablyBootstrap {
    private(set) var database: TablyDatabase?
    private(set) var error: String?
    @ObservationIgnored private var isStoreStarted = false
    let flags: FeatureFlags
    let store = StoreModel()
    let update: AppUpdateModel
    let hold: UpdateHoldModel

    init() {
        #if targetEnvironment(simulator)
            flags = FeatureFlags()
            update = AppUpdateModel()
        #else
            flags = FeatureFlags(source: CloudKitFlagSource())
            update = AppUpdateModel(source: CloudKitAppReleaseSource())
        #endif
        hold = UpdateHoldModel(update: update)
    }

    private func syncsLibrary() async -> Bool {
        #if targetEnvironment(simulator)
            false
        #else
            await ProRule.isPro(isEnforced: flags.isOn(.pro))
        #endif
    }

    func prepare() async {
        guard database == nil else { return }
        error = nil
        if !isStoreStarted {
            isStoreStarted = true
            Task { [store] in await store.start() }
        }
        if update.isRequired {
            await update.refresh(force: true)
        } else {
            Task { await update.refresh() }
        }
        do {
            database = try await TablyServices.shared.database(syncsLibrary: await syncsLibrary())
            Task { await flags.refresh() }
            await hold.attach([])
        } catch {
            self.error = error.localizedDescription
        }
    }
}

#if os(macOS)
    private struct TablySettingsWindow: View {
        @Environment(AppUpdateModel.self) private var update

        var body: some View {
            if update.isRequired {
                UpdateRequiredScreen()
            } else {
                NavigationStack { SettingsScreen() }.modifier(StandaloneProAccess())
            }
        }
    }
#endif

private struct TablyRootView: View {
    @Environment(TablyBootstrap.self) private var bootstrap
    @Environment(AppUpdateModel.self) private var update
    @Environment(\.scenePhase) private var scenePhase
    @State private var window: TablyWindow?
    @State private var launch = LaunchProgress()
    @State private var attempt = 0

    var body: some View {
        Group {
            if update.isRequired {
                UpdateRequiredScreen()
                    .transition(.opacity)
            } else if let window {
                MainScreen().tablyWindow(window).environment(launch)
            } else if let error = bootstrap.error {
                LaunchFailureScreen(message: error) { attempt += 1 }
            } else {
                SplashScreen(progress: launch.fraction, status: launch.status)
            }
        }
        .animation(.easeOut(duration: 0.2), value: update.isRequired)
        .onChange(of: update.isRequired) {
            Task { await bootstrap.hold.apply() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await update.refresh() } }
        }
        .task(id: attempt) {
            guard window == nil else { return }
            await bootstrap.prepare()
            guard !Task.isCancelled else { return }
            if let database = bootstrap.database {
                window = TablyWindow(provider: database)
                launch.finish(.database)
            }
        }
    }
}
