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
        case .home:
            ModelHost(FeedModel(repositories: session.repositories)) {
                FeedScreen()
                    #if !os(tvOS)
                        .toolbar { NewPostToolbar() }
                    #endif
            }
        case .account:
            ModelHost(AccountModel(session: session)) {
                AccountScreen { username in
                    ModelHost(
                        PersonModel(
                            username: username ?? "", repositories: session.repositories,
                            isPlaceholder: username == nil, isOwnProfile: true)
                    ) {
                        PersonScreen()
                    }
                }
            }
        case .settings: SettingsScreen()
        }
    }
}

#if !os(tvOS)
    private struct NewPostToolbar: ToolbarContent {
        @Environment(SessionModel.self) private var session
        @Environment(TablyNavigation.self) private var navigation

        var body: some ToolbarContent {
            ToolbarItem(placement: .primaryAction) {
                Button(session.newPostTitle, systemImage: "square.and.pencil") {
                    navigation.present(.compose(.newPost), isSignedIn: session.isSignedIn)
                }
                .tint(Color.primary)
            }
        }
    }
#endif
