import FeatureCore
import Foundation
import TablyDomain

public struct VoteState: Equatable, Sendable {
    public var totals: TabcoinTotals
    public var isSending = false
    public var error: TablyError?
}

enum PendingAction: Equatable {
    case vote(id: String, direction: VoteDirection)
}

extension ContentModel {
    public static var showsVoteControls: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }

    public var postID: String? { publication?.id }

    public var isSignedIn: Bool { session?.isSignedIn ?? false }

    public func tabcoins(of id: String) -> Int {
        votes[id]?.totals.balance ?? votable(id)?.tabcoins.balance ?? 0
    }

    public func canVote(on id: String) -> Bool {
        guard Self.showsVoteControls, let content = votable(id), content.acceptsActions else {
            return false
        }
        guard let username = session?.account?.person.username else { return true }
        return content.reference.username != username
    }

    public func isSendingVote(on id: String) -> Bool { votes[id]?.isSending ?? false }

    public func voteErrorText(on id: String) -> String? { votes[id]?.error?.errorDescription }

    public func vote(on id: String, _ direction: VoteDirection) async {
        guard canVote(on: id), !isSendingVote(on: id), let content = votable(id) else { return }
        if let terms, !terms.isAccepted {
            terms.perform { [weak self] in
                Task { await self?.vote(on: id, direction) }
            }
            return
        }
        guard session?.isSignedIn == true else {
            pendingAction = .vote(id: id, direction: direction)
            accountRequest += 1
            return
        }
        pendingAction = nil
        if direction == .up {
            celebratedID = id
            celebrations += 1
        }
        let previous = votes[id]?.totals ?? content.tabcoins
        votes[id] = VoteState(totals: Self.optimistic(previous, direction), isSending: true)
        do {
            let totals = try await repositories.publications.vote(content.reference, direction)
            votes[id] = VoteState(totals: totals)
            await recordVote(direction, on: content)
        } catch is CancellationError {
            votes[id] = VoteState(totals: previous)
        } catch {
            votes[id] = VoteState(totals: previous, error: error as? TablyError ?? .onSave)
        }
    }

    public func resumePendingAction() async {
        guard session?.isSignedIn == true, let pending = pendingAction else { return }
        pendingAction = nil
        switch pending {
        case .vote(let id, let direction): await vote(on: id, direction)
        }
    }

    public var votablePostID: String? {
        guard Self.showsVoteControls, !isLoading else { return nil }
        return postID
    }

    public func showsVotes(on row: CommentRow) -> Bool {
        Self.showsVoteControls && !row.isRemoved
    }

    public func tabcoinsCountText(on id: String, isCompact: Bool) -> String {
        isCompact
            ? tabcoins(of: id).formatted(.number.locale(.app)) : tabcoinsText(on: id)
    }

    #if DEBUG
        public func previewCelebration() {
            guard let postID = votablePostID else { return }
            celebratedID = postID
            celebrations += 1
        }

        public func previewVoteErrors() {
            for id in [postID].compactMap(\.self) + Array(commentPublications.keys) {
                votes[id] = VoteState(
                    totals: votable(id)?.tabcoins ?? TabcoinTotals(), error: .voteLimit)
            }
        }
    #endif

    public func cancelPendingAction() {
        pendingAction = nil
    }

    public func tabcoinsText(on id: String) -> String {
        String(appLocalized: "\(tabcoins(of: id)) tabcoins")
    }

    var hasPendingAction: Bool { pendingAction != nil }

    func votable(_ id: String) -> Publication? {
        if let publication, publication.id == id { return publication }
        return commentPublications[id]
    }

    static func optimistic(_ totals: TabcoinTotals, _ direction: VoteDirection) -> TabcoinTotals {
        switch direction {
        case .up:
            TabcoinTotals(
                balance: totals.balance + 1, credit: totals.credit + 1, debit: totals.debit)
        case .down:
            TabcoinTotals(
                balance: totals.balance - 1, credit: totals.credit, debit: totals.debit - 1)
        }
    }
}

extension VoteDirection {
    public var symbol: String {
        switch self {
        case .up: "arrowtriangle.up"
        case .down: "arrowtriangle.down"
        }
    }

    public var title: String {
        switch self {
        case .up: String(appLocalized: "Rate Up")
        case .down: String(appLocalized: "Rate Down")
        }
    }
}
