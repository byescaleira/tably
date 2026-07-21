import SwiftUI
import Cosmos
import TablyDomain

/// The feed's root view, built from Cosmos atoms. A ``CosmosScrollView`` of
/// ``CosmosCard``-backed ``FeedRow``s with pull-to-refresh and load-more on
/// appear; loading, failure, and empty states are composed from ``CosmosProgress``
/// / ``CosmosIcon`` / ``CosmosText`` / ``CosmosButton`` rather than the native
/// `ContentUnavailableView`, so every surface flows from the injected
/// ``CosmosTheme``/``CosmosConfiguration``. The view-model is injected by
/// ``FeedFeature``; this view never touches the reducer or the domain protocols.
public struct FeedView: View {
    @State private var viewModel: FeedViewModel
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: FeedViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle("TabNews")
                .task { await viewModel.onAppear() }
                .refreshable { await viewModel.refresh() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.phase {
        case .idle, .loading:
            CosmosProgress()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed where viewModel.state.items.isEmpty:
            failureState
        case .loaded, .loadingMore, .refreshing, .failed:
            feedList
        }
    }

    /// The scrolling feed. Cards live in a ``CosmosScrollView`` + `LazyVStack` so
    /// the card chrome is not doubled up with `List` row chrome, and the last
    /// row's `.onAppear` drives `loadMore`.
    @ViewBuilder
    private var feedList: some View {
        CosmosScrollView {
            LazyVStack(spacing: CosmosSpacingTokens.small) {
                ForEach(viewModel.state.items) { item in
                    FeedRow(item: item)
                        .onAppear {
                            // Load more when the last item scrolls into view.
                            if item.id == viewModel.state.items.last?.id {
                                Task { await viewModel.loadMore() }
                            }
                        }
                }
            }
            .cosmosPadding(.large)
        }
        .overlay(alignment: .bottom) {
            if viewModel.state.phase == .loadingMore {
                CosmosProgress()
                    .padding(.bottom)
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
                Task { await viewModel.load(strategy: viewModel.state.strategy) }
            } label: {
                CosmosText(verbatim: "Tentar novamente")
            }
            .cosmosButtonStyle(.primary)
        }
        .cosmosPadding(.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}