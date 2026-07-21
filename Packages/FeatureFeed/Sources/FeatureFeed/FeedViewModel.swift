import Foundation
import Observation
import TablyDomain

/// The feed's `@MainActor @Observable` view-model — the only writer to
/// ``FeedState``, always through ``FeedReducer``. IO is delegated to the three
/// use-cases; the view-model is the orchestrator that dispatches intent
/// actions, awaits the use-case result, and dispatches the result action.
///
/// `@Observable` (not `ObservableObject`) — the modern Swift Observation macro,
/// compatible with Cosmos and SwiftUI `.task`/`refreshable` without
/// `@StateObject`.
@MainActor
@Observable
public final class FeedViewModel {
    public private(set) var state = FeedState()

    private let load: LoadFeedUseCase
    private let loadMore: LoadMoreUseCase
    private let refresh: RefreshFeedUseCase

    public init(contents: any ContentService) {
        self.load = LoadFeedUseCase(contents: contents)
        self.loadMore = LoadMoreUseCase(contents: contents)
        self.refresh = RefreshFeedUseCase(contents: contents)
    }

    // MARK: Intent entry points (called from the view's `.task` / gestures)

    /// First load on appear; a no-op if the feed is already loaded/loading.
    public func onAppear() async {
        guard state.phase == .idle else { return }
        await load(strategy: state.strategy)
    }

    /// Switch strategy (new / old / relevant) and reload from page 1.
    public func load(strategy: Strategy) async {
        FeedReducer.reduce(&state, .load(strategy))
        FeedReducer.reduce(&state, await load.execute(strategy: strategy))
    }

    /// Pull-to-refresh — reloads page 1 for the current strategy.
    public func refresh() async {
        FeedReducer.reduce(&state, .refresh)
        FeedReducer.reduce(&state, await refresh.execute(strategy: state.strategy))
    }

    /// Load the next page when available.
    public func loadMore() async {
        FeedReducer.reduce(&state, .loadMore)
        guard state.phase == .loadingMore else { return }
        if let action = await loadMore.execute(current: state) {
            FeedReducer.reduce(&state, action)
        } else {
            // Nothing to fetch — reset the stray `.loadingMore` phase.
            state.phase = .loaded
        }
    }

    /// Dismiss the error banner.
    public func clearError() {
        FeedReducer.reduce(&state, .clearError)
    }
}