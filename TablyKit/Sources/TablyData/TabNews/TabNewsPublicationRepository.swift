import Foundation
import TablyAPI
import TablyDomain

struct TabNewsPublicationRepository: PublicationRepository {
    let gateway: TabNewsGateway

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        let response = try await gateway.read(
            TabNewsRoutes.contents(TabNewsConversion.listQuery(query)))
        return TabNewsConversion.page(response.value, info: response.page, query: query)
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        let response = try await gateway.read(
            TabNewsRoutes.contents(of: username, TabNewsConversion.listQuery(query)))
        return TabNewsConversion.page(response.value, info: response.page, query: query)
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        try required(
            await gateway.read(
                TabNewsRoutes.content(username: reference.username, slug: reference.slug)
            ).value)
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        try await gateway.read(
            TabNewsRoutes.children(username: reference.username, slug: reference.slug)
        ).value.compactMap(TabNewsConversion.comment)
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        try required(
            await gateway.read(
                TabNewsRoutes.parent(username: reference.username, slug: reference.slug)
            ).value)
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        try required(
            await gateway.read(
                TabNewsRoutes.root(username: reference.username, slug: reference.slug)
            ).value)
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        try await gateway.read(
            TabNewsRoutes.thumbnail(username: reference.username, slug: reference.slug)
        ).value
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        guard draft.isValid else { throw TablyError.onSave }
        return try required(
            await gateway.write(
                try TabNewsRoutes.createContent(TabNewsConversion.newContent(draft))
            ).value)
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        guard draft.isValid else { throw TablyError.onSave }
        return try required(
            await gateway.write(
                try TabNewsRoutes.updateContent(
                    username: reference.username, slug: reference.slug,
                    TabNewsConversion.update(draft))
            ).value)
    }

    func delete(_ reference: PublicationReference) async throws {
        _ = try await gateway.write(
            try TabNewsRoutes.deleteContent(username: reference.username, slug: reference.slug))
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        let transaction: TabcoinsTransaction = direction == .up ? .credit : .debit
        do {
            return TabNewsConversion.totals(
                try await gateway.write(
                    try TabNewsRoutes.rateContent(
                        username: reference.username, slug: reference.slug, transaction)
                ).value)
        } catch TablyError.badRequest {
            throw TablyError.voteLimit
        }
    }

    private func required(_ payload: ContentPayload) throws -> Publication {
        guard let publication = TabNewsConversion.publication(payload) else {
            throw TablyError.missingRecord
        }
        return publication
    }
}
