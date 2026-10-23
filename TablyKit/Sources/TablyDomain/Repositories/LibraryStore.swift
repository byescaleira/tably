import Foundation
import Synchronization

public protocol LibraryStore: Sendable {
    func reads() async -> [ReadingRecord]
    func read(_ reference: PublicationReference) async -> ReadingRecord?
    func saveRead(_ record: ReadingRecord) async
    func removeRead(_ reference: PublicationReference) async
    func clearReads() async
    func likes() async -> [LikeRecord]
    func saveLike(_ record: LikeRecord) async
    func removeLike(_ reference: PublicationReference) async
    func votes(owner: String) async -> [VoteRecord]
    func saveVote(_ record: VoteRecord) async
    func removeVotes(of reference: PublicationReference, owner: String) async
}

public final class MemoryLibraryStore: LibraryStore {
    private struct State {
        var reads: [String: ReadingRecord] = [:]
        var likes: [String: LikeRecord] = [:]
        var votes: [VoteRecord] = []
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
}
