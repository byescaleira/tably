import SwiftUI
import Cosmos
import TablyDomain

/// The settings screen's root view, built from Cosmos atoms. A native `Form`
/// hosts ``CosmosSection``s: an environment ``CosmosPicker`` (segmented), a
/// "Recompensas" section that renders loading/loaded/failed states from
/// ``CosmosProgress``/`LabeledContent`/``CosmosIcon``+``CosmosText``, and a
/// "Sair" ``CosmosButton`` (danger). The view-model is injected by
/// ``SettingsFeature``; this view never touches the reducer or the domain
/// protocols.
public struct SettingsView: View {
    @State private var viewModel: SettingsViewModel
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            Form {
                environmentSection
                rewardsSection
                signOutSection
            }
            .navigationTitle("Ajustes")
            .task { await viewModel.loadRewards() }
        }
    }

    private var environmentSection: some View {
        CosmosSection("Ambiente") {
            CosmosPicker(verbatim: "Ambiente", selection: environmentBinding) {
                Text("Produção").tag(TablyEnvironment.production)
                Text("Local").tag(TablyEnvironment.local)
            }
            .cosmosPickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private var rewardsSection: some View {
        CosmosSection("Recompensas") {
            switch viewModel.state.phase {
            case .idle, .loading:
                CosmosProgress()
            case .loaded, .signingOut:
                if let user = viewModel.state.user {
                    LabeledContent("TabCoins", value: "\(user.tabcoins)")
                    LabeledContent("TabCash", value: "\(user.tabcash)")
                } else {
                    CosmosText(verbatim: "Indisponível")
                        .cosmosTextStyle(.body)
                        .foregroundStyle(theme.colors.secondary)
                }
            case .failed:
                VStack(spacing: CosmosSpacingTokens.small) {
                    CosmosIcon(systemName: "wifi.exclamationmark")
                        .cosmosTextStyle(.title)
                    CosmosText(verbatim: viewModel.state.error?.message ?? "")
                        .cosmosTextStyle(.caption)
                        .foregroundStyle(theme.colors.secondary)
                    CosmosButton {
                        Task { await viewModel.loadRewards() }
                    } label: {
                        CosmosText(verbatim: "Tentar novamente")
                    }
                    .cosmosButtonStyle(.secondary)
                }
            }
        }
    }

    private var signOutSection: some View {
        CosmosSection {
            CosmosButton {
                Task { await viewModel.signOut() }
            } label: {
                CosmosText(verbatim: "Sair")
            }
            .cosmosButtonStyle(.danger)
            .cosmosEnabled(viewModel.state.phase != .signingOut)
        }
    }

    /// Bridges `state.environment` to the picker's `selection:` binding by
    /// routing through the reducer (so all state mutations stay in
    /// ``SettingsReducer``).
    private var environmentBinding: Binding<TablyEnvironment> {
        Binding(
            get: { viewModel.state.environment },
            set: { viewModel.switchEnvironment($0) }
        )
    }
}