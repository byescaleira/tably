import Foundation
import Synchronization

public protocol LibraryStore: Sendable {
    func reads() async -> [ReadingRecord]
    func read(_ reference: PublicationReference) async -> ReadingRecord?
    func saveRead(_ record: ReadingRecord) async
    func recordRead(_ publication: Publication, openedAt: Date?, progress: Double) async
        -> ReadingRecord
    func removeRead(_ reference: PublicationReference) async
    func clearReads() async
    func likes() async -> [LikeRecord]
    func saveLike(_ record: LikeRecord) async
    func removeLike(_ reference: PublicationReference) async
    func votes(owner: String) async -> [VoteRecord]
    func saveVote(_ record: VoteRecord) async
    func removeVotes(of reference: PublicationReference, owner: String) async
    func balances(owner: String) async -> [BalanceRecord]
    func saveBalance(_ record: BalanceRecord) async
}

public final class MemoryLibraryStore: LibraryStore {
    private struct State {
        var reads: [String: ReadingRecord] = [:]
        var likes: [String: LikeRecord] = [:]
        var votes: [VoteRecord] = []
        var balances: [BalanceRecord] = []
    }

    private let state = Mutex(State())

    public init() {}

    public func reads() async -> [ReadingRecord] {
        state.withLock { $0.reads.values.sorted { $0.openedAt > $1.openedAt } }
    }

    public func read(_ reference: PublicationReference) async -> ReadingRecord? {
        state.withLock { $0.reads[reference.key] }
    }

    public func saveRead(_ record: ReadingRecord) async {
        state.withLock { state in
            state.reads[record.reference.key] = record
            let overflow = state.reads.count - ReadingProgress.readLimit
            guard overflow > 0 else { return }
            let oldest = state.reads.values.sorted { $0.openedAt < $1.openedAt }.prefix(overflow)
            for record in oldest { state.reads[record.reference.key] = nil }
        }
    }

    public func recordRead(_ publication: Publication, openedAt: Date?, progress: Double) async
        -> ReadingRecord
    {
        let key = publication.reference.key
        let saved = state.withLock { state in
            let existing = state.reads[key]
            return ReadingRecord(
                publication: publication, openedAt: openedAt ?? existing?.openedAt ?? .now,
                progress: max(progress, existing?.progress ?? 0))
        }
        await saveRead(saved)
        return saved
    }

    public func removeRead(_ reference: PublicationReference) async {
        state.withLock { $0.reads[reference.key] = nil }
    }

    public func clearReads() async {
        state.withLock { $0.reads = [:] }
    }

    public func likes() async -> [LikeRecord] {
        state.withLock { $0.likes.values.sorted { $0.likedAt > $1.likedAt } }
    }

    public func saveLike(_ record: LikeRecord) async {
        state.withLock { $0.likes[record.reference.key] = record }
    }

    public func removeLike(_ reference: PublicationReference) async {
        state.withLock { $0.likes[reference.key] = nil }
    }

    public func votes(owner: String) async -> [VoteRecord] {
        state.withLock { state in
            state.votes.filter { $0.owner == owner }.sorted { $0.votedAt > $1.votedAt }
        }
    }

    public func saveVote(_ record: VoteRecord) async {
        state.withLock { $0.votes.append(record) }
    }

    public func removeVotes(of reference: PublicationReference, owner: String) async {
        state.withLock { $0.votes.removeAll { $0.reference == reference && $0.owner == owner } }
    }

    public func balances(owner: String) async -> [BalanceRecord] {
        state.withLock { state in
            state.balances.filter { $0.owner == owner }.sorted { $0.day < $1.day }
        }
    }

    public func saveBalance(_ record: BalanceRecord) async {
        state.withLock { state in
            state.balances.removeAll { $0.owner == record.owner && $0.day == record.day }
            state.balances.append(record)
            let mine = state.balances.filter { $0.owner == record.owner }.sorted { $0.day < $1.day }
            let overflow = mine.count - BalanceTrend.keptDays
            guard overflow > 0 else { return }
            let dropped = Set(mine.prefix(overflow).map(\.day))
            state.balances.removeAll { $0.owner == record.owner && dropped.contains($0.day) }
        }
    }
}
