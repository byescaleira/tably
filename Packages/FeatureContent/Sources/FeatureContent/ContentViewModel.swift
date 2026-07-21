import Foundation
import Observation
import TablyDomain

/// The content detail feature's `@MainActor @Observable` view-model — the only
/// writer to ``ContentState``, always through ``ContentReducer``. IO is
/// delegated to the four use-cases; the view-model is the orchestrator that
/// dispatches intent actions, awaits the use-case result, and dispatches the
/// result action.
///
/// `@Observable` (not `ObservableObject`) — the modern Swift Observation macro,
/// compatible with Cosmos and SwiftUI `.task`/`refreshable` without
/// `@StateObject`.
@MainActor
@Observable
public final class ContentViewModel {
    public private(set) var state = ContentState()

    private let load: LoadContentUseCase
    private let vote: VoteUseCase
    private let compose: CreateContentUseCase
    private let delete: DeleteContentUseCase

    public init(contents: any ContentService, tree: any ContentTreeService, tabcoins: any TabCoinService) {
        self.load = LoadContentUseCase(contents: contents, tree: tree)
        self.vote = VoteUseCase(tabcoins: tabcoins)
        self.compose = CreateContentUseCase(contents: contents)
        self.delete = DeleteContentUseCase(contents: contents)
    }

    // MARK: Intent entry points (called from the view's `.task` / gestures)

    /// Load the root post and its children.
    public func load(username: String, slug: String) async {
        ContentReducer.reduce(&state, .load(username: username, slug: slug))
        let actions = await load.execute(username: username, slug: slug)
        for action in actions {
            ContentReducer.reduce(&state, action)
        }
    }

    /// Vote credit/debit on a content. A no-op if a vote is already in flight.
    public func vote(username: String, slug: String, transaction: TransactionType) async {
        guard !state.voteInFlight else { return }
        ContentReducer.reduce(&state, .vote(username: username, slug: slug, transaction: transaction))
        let action = await vote.execute(username: username, slug: slug, transaction: transaction)
        ContentReducer.reduce(&state, action)
    }

    /// Compose a reply (or root post) from `body`.
    public func compose(_ body: CreateContentBody) async {
        ContentReducer.reduce(&state, .compose(body))
        let action = await compose.execute(body: body)
        ContentReducer.reduce(&state, action)
    }

    /// Delete a content. On success, resets the submitting phase (the caller
    /// may then reload or navigate away).
    public func delete(username: String, slug: String, mode: ContentDeleteMode) async {
        ContentReducer.reduce(&state, .delete(username: username, slug: slug, mode: mode))
        if let action = await delete.execute(username: username, slug: slug, mode: mode) {
            ContentReducer.reduce(&state, action)
        } else {
            state.phase = .loaded
        }
    }

    /// Dismiss the error banner.
    public func clearError() {
        ContentReducer.reduce(&state, .clearError)
    }
}