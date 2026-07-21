import Foundation
import TablyDomain

/// The pure content detail reducer — a single function from
/// `(state, action) -> state`. No IO, no actor hops, no Nebula primitives
/// beyond ``NebulaError``; fully testable. The view-model is the only caller in
/// production.
public enum ContentReducer {
    /// Mutates `state` for `action`. In-out keeps the value-type semantics
    /// explicit (the view-model reassigns `state` after the call).
    public static func reduce(_ state: inout ContentState, _ action: ContentAction) {
        switch action {
        // MARK: Intent

        case .load:
            state.phase = .loading
            state.root = nil
            state.children = []
            state.error = nil

        case .vote:
            // Guard: ignore a second vote while one is already in flight, so a
            // double-tap on "Votar" doesn't fire two requests.
            guard !state.voteInFlight else { return }
            state.voteInFlight = true

        case .compose:
            state.phase = .submitting
            state.error = nil

        case .delete:
            state.phase = .submitting
            state.error = nil

        case .clearError:
            state.error = nil

        // MARK: Result

        case .contentLoaded(let content):
            state.root = content
            state.phase = .loaded
            state.error = nil

        case .childrenLoaded(let children):
            state.children = children
            state.phase = .loaded
            state.error = nil

        case .voteResult(let username, let slug, let result):
            state.voteInFlight = false
            if var root = state.root, root.ownerUsername == username, root.slug == slug {
                applyVote(result, to: &root)
                state.root = root
            }
            for index in state.children.indices {
                guard state.children[index].ownerUsername == username,
                      state.children[index].slug == slug else { continue }
                applyVote(result, to: &state.children[index])
            }

        case .composeDone(let content):
            // A newly created reply is prepended to the children list so it
            // appears at the top of the thread.
            state.children.insert(content, at: 0)
            state.phase = .loaded
            state.error = nil

        case .failed(let error):
            // A failure while content is already shown keeps it visible (the
            // user keeps the last good thread) and records the error for a
            // banner; a failure with no root drops to `.failed` (full-screen).
            state.phase = state.root == nil ? .failed : .loaded
            state.error = error
        }
    }

    /// Replaces a content's tabcoin counts with the vote result. The caller
    /// has already matched the content by `ownerUsername` + `slug` (the pair the
    /// vote endpoint addresses; `id` is not knowable from the vote call alone).
    private static func applyVote(_ result: TabCoinVoteResult, to content: inout Content) {
        content = Content(
            id: content.id,
            ownerId: content.ownerId,
            parentId: content.parentId,
            slug: content.slug,
            title: content.title,
            body: content.body,
            status: content.status,
            type: content.type,
            sourceUrl: content.sourceUrl,
            publishedAt: content.publishedAt,
            deletedAt: content.deletedAt,
            ownerUsername: content.ownerUsername,
            tabcoins: result.tabcoins,
            tabcoinsCredit: result.tabcoinsCredit,
            tabcoinsDebit: result.tabcoinsDebit,
            childrenDeepCount: content.childrenDeepCount,
            children: content.children,
            createdAt: content.createdAt,
            updatedAt: content.updatedAt
        )
    }
}