import Foundation
import TablyDomain

// MARK: - Load feed (first page / strategy switch)

/// Loads the first page of the feed for a strategy. Returns the
/// ``FeedAction/feedLoaded`` result (or ``FeedAction/failed``) for the
/// view-model to dispatch — the use-case performs the domain call but never
/// touches state directly.
public struct LoadFeedUseCase: Sendable {
    private let contents: any ContentService
    public init(contents: any ContentService) { self.contents = contents }

    public func execute(strategy: Strategy) async -> FeedAction {
        do {
            let (items, pagination) = try await contents.listContents(
                query: ListContentsQuery(page: 1, perPage: 30, strategy: strategy)
            )
            return .feedLoaded(items: items, pagination: pagination, strategy: strategy)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Load more (next page)

/// Loads the next page when ``FeedState/hasMore``. Returns `nil` when there is
/// no next page to fetch (the view-model then resets a stray `.loadingMore`
/// phase), otherwise the ``FeedAction/moreLoaded``/``.failed`` action.
public struct LoadMoreUseCase: Sendable {
    private let contents: any ContentService
    public init(contents: any ContentService) { self.contents = contents }

    public func execute(current: FeedState) async -> FeedAction? {
        guard let pagination = current.pagination, let next = pagination.nextPage else {
            return nil
        }
        do {
            let (items, newPagination) = try await contents.listContents(
                query: ListContentsQuery(page: next, perPage: pagination.perPage, strategy: current.strategy)
            )
            return .moreLoaded(items: items, pagination: newPagination)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Refresh (pull-to-refresh, keeps current strategy)

/// Refreshes the first page for the current strategy. Semantically distinct
/// from `LoadFeedUseCase` so the reducer can drive a `.refreshing` phase and the
/// view-model can animate a pull-to-refresh independently.
public struct RefreshFeedUseCase: Sendable {
    private let contents: any ContentService
    public init(contents: any ContentService) { self.contents = contents }

    public func execute(strategy: Strategy) async -> FeedAction {
        do {
            let (items, pagination) = try await contents.listContents(
                query: ListContentsQuery(page: 1, perPage: 30, strategy: strategy)
            )
            return .feedLoaded(items: items, pagination: pagination, strategy: strategy)
        } catch {
            return .failed(error)
        }
    }
}