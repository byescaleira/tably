import Foundation

public protocol PublicationRepository: Sendable {
    func feed(_ query: FeedQuery) async throws -> Page<Publication>
    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication>
    func publication(_ reference: PublicationReference) async throws -> Publication
    func comments(of reference: PublicationReference) async throws -> [CommentNode]
    func parent(of reference: PublicationReference) async throws -> Publication
    func root(of reference: PublicationReference) async throws -> Publication
    func thumbnail(of reference: PublicationReference) async throws -> Data
    func publish(_ draft: PublicationDraft) async throws -> Publication
    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    func delete(_ reference: PublicationReference) async throws
    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
}
