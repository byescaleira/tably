import FeatureAccount
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureLibrary
import FeatureSettings
import SwiftUI
import TablyDesignSystem

struct SectionScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(LibraryState.self) private var library
    let section: AppSection

    @ViewBuilder var body: some View {
        switch section {
        case .home:
            ModelHost(
                HomeModel(repositories: session.repositories, session: session, library: library)
            ) {
                HomeScreen()
            }
        case .feed:
            ModelHost(FeedModel(repositories: session.repositories)) {
                FeedScreen()
                    #if !os(tvOS)
                        .toolbar { NewPostToolbar() }
                    #endif
            }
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
            FixedToolbarSpacer(placement: .primaryAction)
        }
    }
#endif
