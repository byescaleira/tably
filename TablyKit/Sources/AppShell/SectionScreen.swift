import FeatureAccount
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureLibrary
import FeatureSearch
import FeatureSettings
import FeatureStore
import SwiftUI

struct SectionScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(LibraryState.self) private var library
    @Environment(\.featureFlags) private var flags
    @Environment(StoreModel.self) private var store
    @Environment(SavedLibrary.self) private var saved
    let section: AppSection

    @ViewBuilder var body: some View {
        switch section {
        case .home:
            ModelHost(
                HomeModel(
                    repositories: session.repositories, session: session, library: library,
                    isProOn: { [store, flags] in ProGate.isPro(store: store, flags: flags) })
            ) {
                HomeScreen()
            }
        case .feed:
            FeedHost()
        case .library:
            ModelHost(LibraryModel(library: library, session: session, saved: saved)) {
                LibraryScreen()
            }
        case .settings:
            ModelHost(AccountModel(session: session)) {
                SettingsScreen(title: "Settings") {
                    AccountTopSections()
                } bottom: {
                    AccountBottomSections()
                }
                .modifier(AccountGuides())
            }
        case .search:
            TrendingHost()
        }
    }
}
