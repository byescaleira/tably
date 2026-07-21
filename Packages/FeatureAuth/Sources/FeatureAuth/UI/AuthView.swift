import SwiftUI
import Cosmos
import TablyDomain

/// The auth feature's root view, built from Cosmos atoms. A native `Form`
/// (Cosmos does not wrap `Form`) whose sections are ``CosmosSection``s holding
/// ``CosmosTextField`` / ``CosmosSecureField`` form controls and
/// ``CosmosButton``s that auto-disable via `.cosmosLoading(_)` while the
/// view-model is submitting. Loading state surfaces as a ``CosmosProgress``;
/// errors render as a ``CosmosLabel`` in the theme's `error` color. All chrome
/// and typography flow from the ``CosmosTheme``/``CosmosConfiguration`` injected
/// at the app root — this view names no color, font, or metric inline, and never
/// touches the reducer or domain protocols. The view-model is injected by
/// ``AuthFeature``.
public struct AuthView: View {
    @State private var viewModel: AuthViewModel
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: AuthViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            Form {
                loginSection
                registerSection
                if let error = viewModel.state.error {
                    CosmosSection {
                        CosmosLabel(verbatim: error.message, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(theme.colors.error)
                    }
                }
            }
            .navigationTitle("TabNews")
        }
    }

    @ViewBuilder
    private var loginSection: some View {
        CosmosSection(verbatim: "Entrar") {
            CosmosTextField(verbatim: "Email", text: Binding(
                get: { viewModel.state.email },
                set: { viewModel.setEmail($0) }
            ))
            .textContentType(.emailAddress)

            CosmosSecureField(verbatim: "Senha", text: Binding(
                get: { viewModel.state.password },
                set: { viewModel.setPassword($0) }
            ))

            CosmosButton {
                Task { await viewModel.login() }
            } label: {
                CosmosText(verbatim: "Entrar")
            }
            .cosmosButtonStyle(.primary)
            .cosmosLoading(viewModel.state.phase == .submitting)

            if viewModel.state.phase == .submitting {
                CosmosProgress()
            }
        }
    }

    @ViewBuilder
    private var registerSection: some View {
        CosmosSection(verbatim: "Criar conta") {
            CosmosTextField(verbatim: "Nome de usuário", text: Binding(
                get: { viewModel.state.username },
                set: { viewModel.setUsername($0) }
            ))
            .textContentType(.username)

            CosmosButton {
                Task { await viewModel.register() }
            } label: {
                CosmosText(verbatim: "Criar conta")
            }
            .cosmosButtonStyle(.primary)
            .cosmosLoading(viewModel.state.phase == .submitting)
        }
    }
}