import FeatureCore
import SwiftUI
import TablyDomain

@MainActor
public struct TablyWindow {
    public let session: SessionModel
    public let navigation: TablyNavigation

    public init(provider: any RepositoryProvider) {
        session = SessionModel(repositories: provider.repositories)
        navigation = TablyNavigation()
    }
}

extension View {
    public func tablyWindow(_ window: TablyWindow) -> some View {
        environment(window.session)
            .environment(window.navigation)
    }
}
