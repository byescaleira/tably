import FeatureAccount
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureLibrary
import FeatureSearch
import FeatureSettings
import FeatureSources
import FeatureStore
import SwiftUI

struct SectionModels<Content: View>: View {
    @Environment(SessionModel.self) private var session
    @Environment(LibraryState.self) private var library
    @Environment(SourceLibrary.self) private var sources
    @Environment(TrendingState.self) private var trending
    @Environment(\.featureFlags) private var flags
    @Environment(StoreModel.self) private var store
    @Environment(SavedLibrary.self) private var saved
    let section: AppSection
    @ViewBuilder let content: Content

    @ViewBuilder var body: some View {
        switch section {
        case .home:
            ModelHost(
                HomeModel(
                    repositories: session.repositories, session: session, library: library,
                    isProOn: { [store, flags] in ProGate.isPro(store: store, flags: flags) })
            ) {
                content
            }
        case .feed:
            ModelHost(FeedModel(repositories: session.repositories, library: library)) {
                ModelHost(
                    SourcesModel(
                        library: sources, filters: library,
                        isPro: { [store, flags] in ProGate.isPro(store: store, flags: flags) })
                ) {
                    content
                }
            }
        case .library:
            ModelHost(LibraryModel(library: library, session: session, saved: saved)) {
                content
            }
        case .settings:
            ModelHost(AccountModel(session: session)) {
                content
            }
        case .search:
            ModelHost(TrendingModel(state: trending, filters: library)) {
                content
            }
        }
    }
}

struct SectionScreen: View {
    let section: AppSection

    @ViewBuilder var body: some View {
        switch section {
        case .home:
            HomeScreen()
        case .feed:
            FeedSwitch()
        case .library:
            LibraryScreen()
        case .settings:
            SettingsScreen(title: "Settings") {
                AccountTopSections()
            } bottom: {
                AccountBottomSections()
            }
            .modifier(AccountGuides())
        case .search:
            TrendingScreen()
        }
    }
}
