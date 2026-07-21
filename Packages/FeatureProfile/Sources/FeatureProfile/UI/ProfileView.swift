import SwiftUI
import Cosmos
import TablyDomain

/// The profile's root view, built from Cosmos atoms. A SwiftUI `Form` shell with
/// `CosmosSection`/`CosmosButton`/`CosmosProgress` and a composed failure state;
/// the `UI/` folder is where Cosmos atoms land in the UI phase without touching
/// the reducer or view-model. The view-model is injected by ``ProfileFeature``.
public struct ProfileView: View {
    @State private var viewModel: ProfileViewModel
    @State private var isEditing = false
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: ProfileViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle(viewModel.state.user?.username ?? "Perfil")
                .task { if viewModel.state.phase == .idle { await viewModel.loadSelf() } }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.phase {
        case .idle, .loading:
            CosmosProgress()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            failureState
        case .loaded, .saving:
            if isEditing {
                ProfileEditView(viewModel: viewModel, isEditing: $isEditing)
            } else {
                profileDetail
            }
        }
    }

    @ViewBuilder
    private var profileDetail: some View {
        Form {
            if let user = viewModel.state.user {
                CosmosSection("Perfil") {
                    LabeledContent("Usuário", value: "@\(user.username)")
                    LabeledContent("TabCoins", value: "\(user.tabcoins)")
                    LabeledContent("TabCash", value: "\(user.tabcash)")
                    if !user.description.isEmpty {
                        LabeledContent("Descrição", value: user.description)
                    }
                }
                if viewModel.state.isSelf {
                    CosmosButton {
                        viewModel.beginEdit()
                        isEditing = true
                    } label: {
                        CosmosText(verbatim: "Editar")
                    }
                    .cosmosButtonStyle(.primary)
                }
            }
        }
    }

    /// Composed-from-atoms failure state (no native `ContentUnavailableView`):
    /// icon + headline + the backend's pt-BR error message + a retry button.
    @ViewBuilder
    private var failureState: some View {
        VStack(spacing: CosmosSpacingTokens.medium) {
            CosmosIcon(systemName: "person.crop.circle.badge.exclamationmark")
                .cosmosTextStyle(.largeTitle)
            CosmosText(verbatim: "Não foi possível carregar")
                .cosmosTextStyle(.headline)
            if let message = viewModel.state.error?.message, !message.isEmpty {
                CosmosText(verbatim: message)
                    .cosmosTextStyle(.body)
                    .foregroundStyle(theme.colors.secondary)
                    .multilineTextAlignment(.center)
            }
            CosmosButton {
                Task { await viewModel.loadSelf() }
            } label: {
                CosmosText(verbatim: "Tentar novamente")
            }
            .cosmosButtonStyle(.primary)
        }
        .cosmosPadding(.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The edit form — drives ``ProfileViewModel/editChanged`` and
/// ``ProfileViewModel/save``. Built from Cosmos atoms: `CosmosSection`,
/// `CosmosTextField`, `CosmosToggle`, and `CosmosButton` (no `role:` — cancel
/// maps to `.cosmosButtonStyle(.secondary)`).
public struct ProfileEditView: View {
    @Bindable var viewModel: ProfileViewModel
    @Binding var isEditing: Bool

    @State private var description: String = ""
    @State private var notifications: Bool = false

    public init(viewModel: ProfileViewModel, isEditing: Binding<Bool>) {
        self.viewModel = viewModel
        self._isEditing = isEditing
    }

    public var body: some View {
        Form {
            CosmosSection("Editar perfil") {
                CosmosTextField(text: $description, axis: .vertical) {
                    CosmosText(verbatim: "Descrição")
                }
                .lineLimit(3...)
                CosmosToggle("Notificações", isOn: $notifications)
            }
            CosmosSection {
                CosmosButton {
                    viewModel.editChanged(
                        UpdateUserBody(
                            description: description,
                            notifications: notifications
                        )
                    )
                    Task {
                        await viewModel.save()
                        isEditing = false
                    }
                } label: {
                    CosmosText(verbatim: "Salvar")
                }
                .cosmosButtonStyle(.primary)
                CosmosButton {
                    isEditing = false
                } label: {
                    CosmosText(verbatim: "Cancelar")
                }
                .cosmosButtonStyle(.secondary)
            }
        }
        .onAppear {
            description = viewModel.state.editBuffer.description ?? ""
            notifications = viewModel.state.editBuffer.notifications ?? false
        }
    }
}