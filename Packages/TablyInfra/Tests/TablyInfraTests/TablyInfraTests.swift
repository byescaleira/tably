import Testing
import Foundation
import SwiftData
import Nebula
import TablyDomain
@testable import TablyInfra

@Suite("TablyInfra", .serialized)
struct TablyInfraTests {

    // MARK: - Model container

    @Test("TablyModelContainer.make builds an in-memory container")
    func containerMakesInMemory() throws {
        let container = try TablyModelContainer.make(inMemory: true)
        // Producing a context exercises the container without asserting on
        // `Schema`'s (SDK-version-varying) surface; the cache tests below
        // exercise both registered models end-to-end.
        let context = ModelContext(container)
        _ = context
    }

    // MARK: - SwiftDataContentCache

    private static let sampleContent = Content(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        ownerId: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        slug: "hello",
        title: "Hello",
        body: "body",
        status: .published,
        type: .content,
        ownerUsername: "user",
        tabcoins: 5,
        tabcoinsCredit: 7,
        tabcoinsDebit: 2,
        childrenDeepCount: 0,
        createdAt: Date(timeIntervalSince1970: 1_753_016_091),
        updatedAt: Date(timeIntervalSince1970: 1_753_016_500)
    )

    @Test("SwiftDataContentCache stores, reads back, and invalidates a page")
    func cacheRoundTrip() async throws {
        let container = try TablyModelContainer.make(inMemory: true)
        let cache = SwiftDataContentCache(container: container)
        let query = ListContentsQuery(page: 1, perPage: 30, strategy: .relevant)
        let pagination = Pagination(
            currentPage: 1, perPage: 30, totalRows: 45, lastPage: 2,
            nextPage: 2, previousPage: nil
        )

        // Miss before storing.
        let miss = try await cache.cachedContents(query: query)
        #expect(miss == nil)

        try await cache.storeContents([Self.sampleContent], pagination: pagination, for: query)

        let hit = try #require(try await cache.cachedContents(query: query))
        #expect(hit.items.count == 1)
        #expect(hit.items.first?.slug == "hello")
        #expect(hit.items.first?.status == .published)
        #expect(hit.pagination?.totalRows == 45)
        #expect(hit.pagination?.nextPage == 2)

        try await cache.invalidateContents()
        let afterInvalidate = try await cache.cachedContents(query: query)
        #expect(afterInvalidate == nil)
    }

    @Test("SwiftDataContentCache isolates pages by strategy/page/perPage")
    func cacheIsolatesByKey() async throws {
        let container = try TablyModelContainer.make(inMemory: true)
        let cache = SwiftDataContentCache(container: container)

        let q1 = ListContentsQuery(page: 1, perPage: 30, strategy: .relevant)
        let q2 = ListContentsQuery(page: 1, perPage: 30, strategy: .new)
        try await cache.storeContents([Self.sampleContent], pagination: nil, for: q1)

        // A different strategy is a cache miss.
        let other = try await cache.cachedContents(query: q2)
        #expect(other == nil)

        let same = try #require(try await cache.cachedContents(query: q1))
        #expect(same.items.count == 1)
    }

    // MARK: - KeychainSessionTokenStore

    @Test("KeychainSessionTokenStore round-trips store / read / clear")
    func keychainRoundTrip() async throws {
        // Use the login-keychain path (`useDataProtectionKeychain: false`) — the
        // Nebula-recommended override for an unsigned test host (avoids
        // `errSecMissingEntitlement`). Unique account per run prevents collisions
        // with leftover items from prior runs.
        let account = "session-token-test-\(UUID().uuidString)"
        let store = KeychainSessionTokenStore(
            keychain: NebulaKeychain(.init(
                service: "tably-tests",
                accessible: .whenUnlocked,
                useDataProtectionKeychain: false
            )),
            account: account
        )

        #expect(try await store.currentToken() == nil)

        try await store.store(token: "sess-token-96hex")
        #expect(try await store.currentToken() == "sess-token-96hex")

        try await store.clear()
        #expect(try await store.currentToken() == nil)
    }
}