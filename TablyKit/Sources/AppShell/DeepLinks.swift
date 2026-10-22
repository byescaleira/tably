import FeatureCore
import SwiftUI

struct DeepLinks: ViewModifier {
    @Environment(TablyNavigation.self) private var navigation
    @Environment(SessionModel.self) private var session

    func body(content: Content) -> some View {
        content
            .onOpenURL(perform: handle)
            .onChange(of: TablyServices.shared.pendingURL, initial: true) { _, url in
                guard let url else { return }
                TablyServices.shared.pendingURL = nil
                handle(url)
            }
            .task { handleLaunchArgument() }
    }

    private func handleLaunchArgument() {
        #if DEBUG
            guard let value = UserDefaults.standard.string(forKey: "tably.developer.openURL"),
                let url = URL(string: value)
            else { return }
            UserDefaults.standard.removeObject(forKey: "tably.developer.openURL")
            handle(url)
        #endif
    }

    private func handle(_ url: URL) {
        guard DeepLink.handles(url) else { return }
        #if DEBUG
            if url.host() == "developer", url.lastPathComponent == "tv-sign-in" {
                session.previewTransfer()
                return
            }
        #endif
        switch DeepLink(url: url) {
        case .section(let section):
            navigation.selectedSection = section
        case .route(.signIn, let section), .route(.signUp, let section),
            .route(.recovery, let section):
            navigation.selectedSection = section
            if case .route(let route, _) = DeepLink(url: url) { navigation.present(route) }
        case .route(let route, let section):
            navigation.open(route, in: section)
        }
    }
}
