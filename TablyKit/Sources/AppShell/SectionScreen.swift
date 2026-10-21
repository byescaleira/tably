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
        case .settings: SettingsScreen()
        }
    }
}
