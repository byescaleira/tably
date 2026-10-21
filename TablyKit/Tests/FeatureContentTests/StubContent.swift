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
        return try result.get()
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
        return try commentsResult.get()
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
        throw TablyError.onFetch
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

final class Calls: Sendable {
    private let storage = Mutex((count: 0, isFailing: false))

    var count: Int { storage.withLock { $0.count } }

    var isFailing: Bool { storage.withLock { $0.isFailing } }

    func record() {
        storage.withLock { $0.count += 1 }
    }

    func fail() {
        storage.withLock { $0.isFailing = true }
    }
}
