import FeatureAccount
import FeatureCore
import FeatureFeed
import FeatureSettings
import SwiftUI

struct SectionScreen: View {
    @Environment(SessionModel.self) private var session
    let section: AppSection

    @ViewBuilder var body: some View {
        switch section {
        case .home: ModelHost(FeedModel(repositories: session.repositories)) { FeedScreen() }
        case .account:
            ModelHost(AccountModel(session: session)) {
                AccountScreen { username in
                    ModelHost(
                        PersonModel(
                            username: username ?? "", repositories: session.repositories,
                            isPlaceholder: username == nil)
                    ) {
                        PersonScreen()
                    }
                }
            }
        case .settings: SettingsScreen()
        }
    }
}
