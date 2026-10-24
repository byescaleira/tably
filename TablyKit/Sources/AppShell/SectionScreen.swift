import FeatureAccount
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureLibrary
import FeatureSearch
import FeatureSettings
import SwiftUI

struct SectionScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(LibraryState.self) private var library
    @Environment(\.featureFlags) private var flags
    let section: AppSection

    @ViewBuilder var body: some View {
        switch section {
        case .home:
            ModelHost(
                HomeModel(
                    repositories: session.repositories, session: session, library: library,
                    isProOn: { [flags] in flags?.isOn(.pro) == true })
            ) {
                HomeScreen()
            }
        case .feed:
            ModelHost(FeedModel(repositories: session.repositories, library: library)) {
                FeedScreen()
            }
        case .library:
            ModelHost(LibraryModel(library: library, session: session)) {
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
            SearchScreen()
        }
    }
}
