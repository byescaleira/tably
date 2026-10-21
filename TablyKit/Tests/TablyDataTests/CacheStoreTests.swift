import Foundation
import Testing

@testable import TablyData

struct CacheStoreTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)

    @Test func keepsTheLatestCopyOfEachPublication() async throws {
        let cache = try CacheStore.open(inMemory: true)
        try await cache.savePublication(Data("a".utf8), key: "user/post", at: date)
        try await cache.savePublication(
            Data("b".utf8), key: "user/post", at: date.addingTimeInterval(60))
        let stored = try #require(await cache.publication("user/post"))
        #expect(stored.0 == Data("b".utf8))
        #expect(stored.1 == date.addingTimeInterval(60))
        #expect(try await cache.count().publications == 1)
        #expect(await cache.publication("other/post") == nil)
    }

    @Test func dropsTheOldestFeedPagesPastTheirLimit() async throws {
        let cache = try CacheStore.open(inMemory: true)
        try await cache.saveList(Data("t".utf8), key: "comments.a/b", kind: .comments, at: date)
        let limit = CacheStore.ListKind.page.limit
        for index in 0..<(limit + 2) {
            try await cache.saveList(
                Data("\(index)".utf8), key: "feed.\(index)", kind: .page,
                at: date.addingTimeInterval(Double(index + 1)))
        }
        #expect(try await cache.count().lists == limit + 1)
        #expect(await cache.list("feed.0") == nil)
        #expect(await cache.list("feed.1") == nil)
        #expect(await cache.list("feed.2") != nil)
        #expect(await cache.list("comments.a/b") != nil)
    }

    @Test func keepsAtMostFiveHundredPublications() async throws {
        let cache = try CacheStore.open(inMemory: true)
        for index in 0...CacheStore.publicationLimit {
            try await cache.savePublication(
                Data(), key: "user/\(index)", at: date.addingTimeInterval(Double(index)))
        }
        #expect(try await cache.count().publications == CacheStore.publicationLimit)
        #expect(await cache.publication("user/0") == nil)
        #expect(await cache.publication("user/1") != nil)
    }

    @Test func aCorruptedCacheFileIsReplaced() async throws {
        let folder = URL(filePath: NSTemporaryDirectory()).appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "TablyCache.store")
        try Data("isto não é um banco".utf8).write(to: url)
        let cache = try CacheStore.open(inMemory: false, url: url)
        try await cache.savePublication(Data("a".utf8), key: "user/post", at: date)
        #expect(await cache.publication("user/post")?.0 == Data("a".utf8))
    }

    @Test func removesAPublication() async throws {
        let cache = try CacheStore.open(inMemory: true)
        try await cache.savePublication(Data("a".utf8), key: "user/post", at: date)
        try await cache.removePublication("user/post")
        #expect(await cache.publication("user/post") == nil)
    }
}
