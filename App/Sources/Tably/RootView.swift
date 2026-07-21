import SwiftUI
import Cosmos
import TablyDomain
import FeatureAuth
import FeatureFeed
import FeatureContent
import FeatureProfile
import FeatureSettings

/// The root tab shell wiring all five features to the ``AppContainer``. Built
/// from ``CosmosTabView`` using the modern `Tab` content builder so every tab
/// surface flows from the injected ``CosmosTheme``/``CosmosConfiguration``.
/// The "Conteúdo" tab is a temporary manual opener for the content detail
/// feature until feed → content navigation is wired.
public struct RootView: View {
    let container: AppContainer

    public init(container: AppContainer) { self.container = container }

    public var body: some View {
        CosmosTabView {
            Tab("Feed", systemImage: "list.bullet.rectangle") {
                FeedView(viewModel: container.feed.viewModel)
            }

            Tab("Entrar", systemImage: "person.crop.circle.badge.plus") {
                AuthView(viewModel: container.auth.viewModel)
            }

            Tab("Conteúdo", systemImage: "doc.text") {
                ContentOpenerTab(container: container)
            }

            Tab("Perfil", systemImage: "person.circle") {
                ProfileView(viewModel: container.profile.viewModel)
            }

            Tab("Config", systemImage: "gearshape") {
                SettingsView(viewModel: container.settings.viewModel)
            }
        }
    }
}

/// Temporary manual opener for the content detail feature (type a username +
/// slug, open the detail). Replaced by feed-row navigation in the UI phase.
private struct ContentOpenerTab: View {
    let container: AppContainer
    @State private var username = ""
    @State private var slug = ""

    var body: some View {
        NavigationStack {
            Form {
                CosmosSection(verbatim: "Abrir conteúdo") {
                    CosmosTextField(verbatim: "username", text: $username)
                        .textInputAutocapitalization(.never)
                    CosmosTextField(verbatim: "slug", text: $slug)
                        .textInputAutocapitalization(.never)
                    NavigationLink {
                        FeatureContent.ContentView(
                            viewModel: container.content.viewModel,
                            username: username,
                            slug: slug
                        )
                    } label: {
                        CosmosText(verbatim: "Abrir")
                    }
                    .disabled(username.isEmpty || slug.isEmpty)
                }
            }
            .navigationTitle("Conteúdo")
        }
    }
}