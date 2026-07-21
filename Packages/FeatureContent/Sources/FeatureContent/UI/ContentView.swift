import SwiftUI
import Cosmos
import TablyDomain

/// The content detail root view, built from Cosmos atoms. A
/// ``CosmosScrollView`` holds a ``CosmosCard``-backed detail header plus a list
/// of ``CosmosCard``-backed child rows and an embedded ``ComposeView``; loading
/// and failure states are composed from ``CosmosProgress`` /
/// ``CosmosIcon``+``CosmosText``+``CosmosButton`` rather than the native
/// `ContentUnavailableView`, so every surface flows from the injected
/// ``CosmosTheme``/``CosmosConfiguration``. The view-model is injected by
/// ``ContentFeature``; this view never touches the reducer or the domain
/// protocols.
public struct ContentView: View {
    @State private var viewModel: ContentViewModel
    private let username: String
    private let slug: String
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: ContentViewModel, username: String, slug: String) {
        _viewModel = State(initialValue: viewModel)
        self.username = username
        self.slug = slug
    }

    public var body: some View {
        CosmosScrollView {
            content
                .cosmosPadding(.large)
        }
        .navigationTitle(state.root?.title ?? "Publicação")
        .task { await viewModel.load(username: username, slug: slug) }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.phase {
        case .idle, .loading:
            CosmosProgress()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            failureState
        case .loaded, .submitting:
            VStack(alignment: .leading, spacing: CosmosSpacingTokens.large) {
                if let root = viewModel.state.root {
                    detailHeader(root)
                }
                childrenList
            }
        }
    }

    /// Composed-from-atoms failure state (no native `ContentUnavailableView`):
    /// icon + headline + the backend's pt-BR error message + a retry button.
    @ViewBuilder
    private var failureState: some View {
        VStack(spacing: CosmosSpacingTokens.medium) {
            CosmosIcon(systemName: "wifi.exclamationmark")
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
                Task { await viewModel.load(username: username, slug: slug) }
            } label: {
                CosmosText(verbatim: "Tentar novamente")
            }
            .cosmosButtonStyle(.primary)
        }
        .cosmosPadding(.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The root post's detail header, wrapped in a ``CosmosCard``: optional
    /// title (`.title2`), body (`.body`), and a metadata row of owner +
    /// tabcoins + "Votar" credit button.
    @ViewBuilder
    private func detailHeader(_ root: Content) -> some View {
        CosmosCard {
            VStack(alignment: .leading, spacing: CosmosSpacingTokens.small) {
                if let title = root.title {
                    CosmosText(verbatim: title)
                        .cosmosTextStyle(.title2)
                }
                CosmosText(verbatim: root.body)
                    .cosmosTextStyle(.body)
            }
        } body: {
            HStack(spacing: CosmosSpacingTokens.medium) {
                CosmosText(verbatim: "@\(root.ownerUsername)")
                    .cosmosTextStyle(.caption)
                    .foregroundStyle(theme.colors.secondary)
                CosmosLabel(verbatim: "\(root.tabcoins)", systemImage: "arrow.up")
                    .cosmosTextStyle(.caption)
                Spacer()
                CosmosButton {
                    Task { await viewModel.vote(username: root.ownerUsername, slug: root.slug, transaction: .credit) }
                } label: {
                    CosmosText(verbatim: "Votar")
                }
                .cosmosButtonStyle(.primary)
                .cosmosEnabled(!viewModel.state.voteInFlight)
            }
        }
    }

    /// The replies list: a "Respostas" headline followed by a ``CosmosCard``
    /// per child and the embedded ``ComposeView`` entry point.
    @ViewBuilder
    private var childrenList: some View {
        VStack(alignment: .leading, spacing: CosmosSpacingTokens.medium) {
            CosmosText(verbatim: "Respostas")
                .cosmosTextStyle(.headline)
            ForEach(viewModel.state.children) { child in
                childRow(child)
            }
            ComposeView(viewModel: viewModel)
        }
    }

    /// A single child row, wrapped in a ``CosmosCard``: owner caption
    /// (secondary), body subheadline, and a tabcoins + "Votar" credit button
    /// row.
    @ViewBuilder
    private func childRow(_ child: Content) -> some View {
        CosmosCard {
            CosmosText(verbatim: "@\(child.ownerUsername)")
                .cosmosTextStyle(.caption)
                .foregroundStyle(theme.colors.secondary)
            CosmosText(verbatim: child.body)
                .cosmosTextStyle(.subheadline)
        } body: {
            HStack(spacing: CosmosSpacingTokens.small) {
                CosmosLabel(verbatim: "\(child.tabcoins)", systemImage: "arrow.up")
                    .cosmosTextStyle(.caption2)
                Spacer()
                CosmosButton {
                    Task { await viewModel.vote(username: child.ownerUsername, slug: child.slug, transaction: .credit) }
                } label: {
                    CosmosText(verbatim: "Votar")
                }
                .cosmosButtonStyle(.primary)
                .cosmosEnabled(!viewModel.state.voteInFlight)
            }
        }
    }
}

/// Minimal convenience accessor so the view's switch can read the phase without
/// repeating `viewModel.state` at every call site.
private extension ContentView {
    var state: ContentState { viewModel.state }
}