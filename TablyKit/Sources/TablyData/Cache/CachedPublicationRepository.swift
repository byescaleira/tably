import Foundation
import TablyDomain

struct CachedPublicationRepository: PublicationRepository {
    let network: any PublicationRepository
    let cache: CacheStore
    let now: @Sendable () -> Date

    init(
        network: any PublicationRepository, cache: CacheStore,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.network = network
        self.cache = cache
        self.now = now
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        guard query.isCached else { return try await network.feed(query) }
        return try await page(key: CacheKey.feed(query), query: query) {
            try await network.feed(query)
        }
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        try await page(key: CacheKey.contents(of: username, query), query: query) {
            try await network.contents(of: username, query)
        }
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        let key = CacheKey.publication(reference)
        do {
            let publication = try await network.publication(reference)
            try? await cache.savePublication(
                try JSONEncoder().encode(publication), key: key, at: now())
            return publication
        } catch TablyError.offline {
            guard let (data, _) = await cache.publication(key),
                let publication = try? JSONDecoder().decode(Publication.self, from: data)
            else { throw TablyError.offline }
            return publication
        }
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        let key = CacheKey.comments(reference)
        do {
            let comments = try await network.comments(of: reference)
            try? await cache.saveList(
                try JSONEncoder().encode(comments), key: key, kind: .comments, at: now())
            return comments
        } catch TablyError.offline {
            guard let (data, _) = await cache.list(key),
                let comments = try? JSONDecoder().decode([CommentNode].self, from: data)
            else { throw TablyError.offline }
            return comments
        }
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        try await network.parent(of: reference)
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        try await network.root(of: reference)
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        try await network.thumbnail(of: reference)
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        try await network.publish(draft)
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        let publication = try await network.edit(reference, with: draft)
        try? await cache.savePublication(
            try JSONEncoder().encode(publication), key: CacheKey.publication(publication.reference),
            at: now())
        if publication.reference != reference {
            try? await cache.removePublication(CacheKey.publication(reference))
        }
        return publication
    }

    func delete(_ reference: PublicationReference) async throws {
        try await network.delete(reference)
        try? await cache.removePublication(CacheKey.publication(reference))
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        try await network.vote(reference, direction)
    }

    private func page(
        key: String, query: FeedQuery, load: () async throws -> Page<Publication>
    ) async throws -> Page<Publication> {
        do {
            let page = try await load()
            let stored = CachedPage(
                items: page.items, nextPage: page.nextPage, totalCount: page.totalCount)
            try? await cache.saveList(
                try JSONEncoder().encode(stored), key: key, kind: .page, at: now())
            return page
        } catch TablyError.offline {
            guard let (data, date) = await cache.list(key),
                let stored = try? JSONDecoder().decode(CachedPage.self, from: data)
            else { throw TablyError.offline }
            return Page(
                items: stored.items, page: query.page, nextPage: stored.nextPage,
                totalCount: stored.totalCount, source: .cache(date))
        }
    }
}

struct CachedPage: Codable, Sendable {
    let items: [Publication]
    let nextPage: Int?
    let totalCount: Int?
}

enum CacheKey {
    static func feed(_ query: FeedQuery) -> String {
        "feed.\(list(query))"
    }

    static func contents(of username: String, _ query: FeedQuery) -> String {
        "contents.\(username.lowercased()).\(list(query))"
    }

    static func publication(_ reference: PublicationReference) -> String {
        "\(reference.username.lowercased())/\(reference.slug)"
    }

    static func comments(_ reference: PublicationReference) -> String {
        "comments.\(publication(reference))"
    }

    private static func list(_ query: FeedQuery) -> String {
        "\(query.order.rawValue).\(query.scope.rawValue).\(query.page).\(query.pageSize)"
    }
}
