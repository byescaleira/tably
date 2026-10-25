import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct CachedPublicationRepositoryTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)
    private let reference = StubPublications.reference

    private func repository(_ network: StubPublications, cache: CacheStore)
        -> CachedPublicationRepository
    {
        CachedPublicationRepository(network: network, cache: cache, now: { [date] in date })
    }

    private var offline: StubPublications { StubPublications(failure: .offline) }

    @Test func servesTheLastFeedPageWhenOffline() async throws {
        let cache = try CacheStore.open(inMemory: true)
        var online = StubPublications()
        online.page = Page(items: [StubPublications.sample], page: 1, nextPage: 2, totalCount: 40)
        _ = try await repository(online, cache: cache).feed(FeedQuery())
        let page = try await repository(offline, cache: cache).feed(FeedQuery())
        #expect(page.items == [StubPublications.sample])
        #expect(page.nextPage == 2)
        #expect(page.totalCount == 40)
        #expect(page.source == .cache(date))
    }

    @Test func anotherPageIsNotServedFromTheFirst() async throws {
        let cache = try CacheStore.open(inMemory: true)
        _ = try await repository(StubPublications(), cache: cache).feed(FeedQuery())
        await #expect(throws: TablyError.offline) {
            try await repository(offline, cache: cache).feed(FeedQuery(page: 2))
        }
    }

    @Test func offlineWithoutCacheStaysOffline() async throws {
        let cache = try CacheStore.open(inMemory: true)
        await #expect(throws: TablyError.offline) {
            try await repository(offline, cache: cache).contents(of: "rafaelescaleira", FeedQuery())
        }
    }

    @Test func otherErrorsNeverFallBackToTheCache() async throws {
        let cache = try CacheStore.open(inMemory: true)
        _ = try await repository(StubPublications(), cache: cache).publication(reference)
        await #expect(throws: TablyError.missingRecord) {
            try await repository(StubPublications(failure: .missingRecord), cache: cache)
                .publication(reference)
        }
    }

    @Test func readsAPublicationAndItsCommentsOffline() async throws {
        let cache = try CacheStore.open(inMemory: true)
        var online = StubPublications()
        online.tree = [
            .comment(StubPublications.sample, replies: []),
            .hidden(id: "gone", replies: [.comment(StubPublications.sample, replies: [])]),
        ]
        let repository = repository(online, cache: cache)
        _ = try await repository.publication(reference)
        _ = try await repository.comments(of: reference)
        let lowercased = PublicationReference(username: "rafaelescaleira", slug: "post")
        #expect(
            try await self.repository(offline, cache: cache).publication(lowercased)
                == StubPublications.sample)
        #expect(
            try await self.repository(offline, cache: cache).comments(of: reference) == online.tree)
    }

    @Test func deletingForgetsTheCachedCopy() async throws {
        let cache = try CacheStore.open(inMemory: true)
        let online = repository(StubPublications(), cache: cache)
        _ = try await online.publication(reference)
        try await online.delete(reference)
        await #expect(throws: TablyError.offline) {
            try await repository(offline, cache: cache).publication(reference)
        }
    }

    @Test func editingKeepsTheNewVersionForOfflineReading() async throws {
        let cache = try CacheStore.open(inMemory: true)
        var edited = StubPublications.sample
        edited.title = "Título novo"
        var online = StubPublications()
        online.single = edited
        _ = try await repository(online, cache: cache).edit(
            reference, with: PublicationDraft(title: "Título novo", body: "Texto"))
        #expect(
            try await repository(offline, cache: cache).publication(reference).title
                == "Título novo")
    }

    @Test func theAppDatabaseReadsThroughTheCache() throws {
        let repositories = try TablyDatabase.open(inMemory: true).repositories
        let offline = try #require(repositories.publications as? OfflinePublicationRepository)
        #expect(offline.base is CachedPublicationRepository)
    }
}
