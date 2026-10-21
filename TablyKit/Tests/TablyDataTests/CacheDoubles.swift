import Foundation
import TablyDomain

@testable import TablyData

struct StubPublications: PublicationRepository {
    var failure: TablyError?
    var page = Page<Publication>(items: [], page: 1)
    var single: Publication?
    var tree: [CommentNode] = []

    static let reference = PublicationReference(username: "RafaelEscaleira", slug: "post")

    static var sample: Publication {
        var publication = Publication(id: "p1", reference: reference)
        publication.title = "Como aprendi Swift"
        publication.body = "## Começo"
        publication.sourceURL = URL(string: "https://exemplo.com")
        publication.tabcoins = TabcoinTotals(balance: 3, credit: 4, debit: -1)
        publication.publishedAt = Date(timeIntervalSince1970: 1_792_450_247)
        return publication
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> { try answer(page) }
    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        try answer(page)
    }
    func publication(_ reference: PublicationReference) async throws -> Publication {
        try answer(single ?? Self.sample)
    }
    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        try answer(tree)
    }
    func parent(of reference: PublicationReference) async throws -> Publication {
        try answer(Self.sample)
    }
    func root(of reference: PublicationReference) async throws -> Publication {
        try answer(Self.sample)
    }
    func thumbnail(of reference: PublicationReference) async throws -> Data { try answer(Data()) }
    func publish(_ draft: PublicationDraft) async throws -> Publication { try answer(Self.sample) }
    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    { try answer(single ?? Self.sample) }
    func delete(_ reference: PublicationReference) async throws { _ = try answer(()) }
    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    { try answer(TabcoinTotals()) }

    private func answer<Value>(_ value: Value) throws -> Value {
        if let failure { throw failure }
        return value
    }
}
