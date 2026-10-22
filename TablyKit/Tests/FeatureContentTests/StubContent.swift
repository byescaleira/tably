import Foundation
import Synchronization
import TablyData
import TablyDomain

struct StubContent: PublicationRepository {
    static let reference = PublicationReference(username: "filipe", slug: "como-aprendi-swift")

    var result: Result<Publication, TablyError> = .failure(.onFetch)
    var commentsResult: Result<[CommentNode], TablyError> = .success([])
    var rootResult: Result<Publication, TablyError> = .failure(.onFetch)
    let calls = Calls()

    static func comment(_ id: String, by author: String, replies: [CommentNode] = [])
        -> CommentNode
    {
        var comment = Publication(
            id: id, reference: PublicationReference(username: author, slug: "c-\(id)"))
        comment.parentID = "parent"
        comment.body = "Resposta **\(id)**"
        comment.tabcoins = TabcoinTotals(balance: 1)
        return .comment(comment, replies: replies)
    }

    static func post(body: String? = "# Olá\n\nTexto", status: Publication.Status = .published)
        -> Publication
    {
        var post = Publication(id: "1", reference: reference, status: status)
        post.title = "Como aprendi Swift"
        post.body = body
        post.tabcoins = TabcoinTotals(balance: 12)
        post.commentCount = 4
        return post
    }

    func repositories() throws -> Repositories {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = self
        return repositories
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        calls.record()
        if calls.isFailing { throw TablyError.serverUnavailable }
        var post = try result.get()
        if calls.isEdited { post.body = (post.body ?? "") + "\n\nAtualizado depois." }
        return post
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        throw TablyError.onFetch
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        throw TablyError.onFetch
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        calls.record()
        if calls.isFailing { throw TablyError.serverUnavailable }
        let nodes = try commentsResult.get()
        guard calls.isEdited else { return nodes }
        return nodes.map { node in
            guard case .comment(var comment, let replies) = node else { return node }
            comment.body = (comment.body ?? "") + " Atualizado depois."
            return .comment(comment, replies: replies)
        }
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        try rootResult.get()
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        throw TablyError.onFetch
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        throw TablyError.onFetch
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.onFetch
    }

    func delete(_ reference: PublicationReference) async throws {
        if calls.isFailing { throw TablyError.offline }
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        calls.recordVote()
        if calls.isCancellingVotes { throw CancellationError() }
        if calls.isRefusingVotes { throw TablyError.voteLimit }
        return TabcoinTotals(balance: 20, credit: 21, debit: -1)
    }
}

final class Calls: Sendable {
    private let storage = Mutex(
        (
            count: 0, isFailing: false, isEdited: false, votes: 0, isRefusingVotes: false,
            isCancellingVotes: false
        ))

    var count: Int { storage.withLock { $0.count } }

    var isFailing: Bool { storage.withLock { $0.isFailing } }

    var isEdited: Bool { storage.withLock { $0.isEdited } }

    var votes: Int { storage.withLock { $0.votes } }

    var isRefusingVotes: Bool { storage.withLock { $0.isRefusingVotes } }

    func recordVote() {
        storage.withLock { $0.votes += 1 }
    }

    func refuseVotes() {
        storage.withLock { $0.isRefusingVotes = true }
    }

    var isCancellingVotes: Bool { storage.withLock { $0.isCancellingVotes } }

    func cancelVotes() {
        storage.withLock { $0.isCancellingVotes = true }
    }

    func record() {
        storage.withLock { $0.count += 1 }
    }

    func fail() {
        storage.withLock { $0.isFailing = true }
    }

    func edit() {
        storage.withLock { $0.isEdited = true }
    }
}
