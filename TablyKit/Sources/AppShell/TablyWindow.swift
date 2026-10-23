import FeatureCore
import SwiftUI
import TablyDomain

@MainActor
public struct TablyWindow {
    public let session: SessionModel
    public let navigation: TablyNavigation
    public let library: LibraryState

    public init(provider: any RepositoryProvider) {
        let repositories = provider.repositories
        session = SessionModel(repositories: repositories)
        navigation = TablyNavigation()
        library = LibraryState(store: repositories.library)
    }
}

extension View {
    public func tablyWindow(_ window: TablyWindow) -> some View {
        environment(window.session)
            .environment(window.navigation)
            .environment(window.library)
            .task { await window.library.load() }
    }
}
