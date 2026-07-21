import Foundation
import TablyDomain

/// The pure feed reducer — a single function from `(state, action) -> state`.
/// No IO, no actor hops, no Nebula primitives beyond ``NebulaError``; fully
/// testable. The view-model is the only caller in production.
public enum FeedReducer {
    /// Mutates `state` for `action`. In-out keeps the value-type semantics
    /// explicit (the view-model reassigns `state` after the call).
    public static func reduce(_ state: inout FeedState, _ action: FeedAction) {
        switch action {
        case .load(let strategy):
            state.phase = .loading
            state.strategy = strategy
            state.error = nil

        case .refresh:
            state.phase = .refreshing
            state.error = nil

        case .loadMore:
            // Guard: ignore when there is no next page or a load is in flight,
            // so a double-tap on "load more" doesn't fetch twice.
            guard state.hasMore,
                  state.phase != .loading,
                  state.phase != .loadingMore,
                  state.phase != .refreshing
            else { return }
            state.phase = .loadingMore

        case .feedLoaded(let items, let pagination, let strategy):
            state.items = items.map(FeedItem.init)
            state.pagination = pagination
            state.strategy = strategy
            state.phase = .loaded
            state.error = nil

        case .moreLoaded(let items, let pagination):
            // Append, deduping by id in case the server overlaps page boundaries.
            let existing = Set(state.items.map(\.id))
            state.items.append(contentsOf: items.map(FeedItem.init).filter { !existing.contains($0.id) })
            state.pagination = pagination
            state.phase = .loaded
            state.error = nil

        case .failed(let error):
            // A failure while items are already shown keeps them visible (the
            // user keeps the last good page) and records the error for a banner;
            // a failure with an empty list drops to `.failed` (full-screen error).
            state.phase = state.items.isEmpty ? .failed : .loaded
            state.error = error

        case .clearError:
            state.error = nil
        }
    }
}