import FeatureAccount
import FeatureCompose
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureLibrary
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
        case .publish:
            ModelHost(PublishModel(repositories: session.repositories, session: session)) {
                PublishScreen()
            }
            .id(session.account?.person.id)
        case .library:
            ModelHost(LibraryModel(library: library, session: session)) {
                LibraryScreen()
            }
        case .account:
            ModelHost(AccountModel(session: session)) {
                SettingsScreen(title: "You") {
                    AccountTopSections()
                } bottom: {
                    AccountBottomSections()
                }
                .modifier(AccountGuides())
            }
        }
    }
}
