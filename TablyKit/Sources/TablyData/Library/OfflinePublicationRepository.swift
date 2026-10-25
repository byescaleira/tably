import Foundation
import TablyDomain

struct OfflinePublicationRepository: PublicationRepository {
    let base: any PublicationRepository
    let offline: any OfflineStore

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        try await base.feed(query)
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        try await base.contents(of: username, query)
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        do {
            return try await base.publication(reference)
        } catch TablyError.offline {
            guard let saved = await offline.post(reference),
                saved.publication.reference.key == reference.key
            else { throw TablyError.offline }
            return saved.publication
        }
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        do {
            return try await base.comments(of: reference)
        } catch TablyError.offline {
            guard let saved = await offline.post(reference),
                saved.publication.reference.key == reference.key
            else { throw TablyError.offline }
            return saved.comments
        }
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        try await base.parent(of: reference)
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        try await base.root(of: reference)
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        try await base.thumbnail(of: reference)
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        try await base.publish(draft)
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        try await base.edit(reference, with: draft)
    }

    func delete(_ reference: PublicationReference) async throws {
        try await base.delete(reference)
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        try await base.vote(reference, direction)
    }
}
