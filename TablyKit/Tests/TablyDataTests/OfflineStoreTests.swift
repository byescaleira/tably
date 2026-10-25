import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct OfflineStoreTests {
    private func store() -> FileOfflineStore {
        FileOfflineStore(
            root: FileManager.default.temporaryDirectory.appending(
                path: "Saved Posts \(UUID().uuidString)", directoryHint: .isDirectory))
    }

    @Test func aSavedPostIsWrittenReadAndRemoved() async throws {
        let store = store()
        let post = OfflinePost(
            publication: StubPublications.sample, comments: [],
            images: ["https://img.example.com/a.png": "abc"],
            downloadedAt: Date(timeIntervalSince1970: 1))
        try await store.write(post, images: ["abc": Data([1, 2, 3])])
        #expect(await store.post(StubPublications.reference) == post)
        #expect(await store.downloaded() == [StubPublications.reference.key])
        #expect(await store.imageFiles()["abc"] != nil)
        #expect(await store.size() > 0)
        await store.remove(StubPublications.reference)
        #expect(await store.post(StubPublications.reference) == nil)
        #expect(await store.downloaded().isEmpty)
    }

    @Test func rewritingReplacesThePreviousDownload() async throws {
        let store = store()
        var publication = StubPublications.sample
        let first = OfflinePost(publication: publication, comments: [], downloadedAt: .now)
        try await store.write(first, images: ["old": Data([1])])
        publication.body = "Updated"
        let second = OfflinePost(publication: publication, comments: [], downloadedAt: .now)
        try await store.write(second, images: [:])
        #expect(await store.post(StubPublications.reference)?.publication.body == "Updated")
        #expect(await store.imageFiles()["old"] == nil)
    }

    @Test func offlineReadingFallsBackToTheSavedPost() async throws {
        let offline = MemoryOfflineStore()
        let comment = CommentNode.comment(StubPublications.sample, replies: [])
        try await offline.write(
            OfflinePost(
                publication: StubPublications.sample, comments: [comment], downloadedAt: .now),
            images: [:])
        let repository = OfflinePublicationRepository(
            base: StubPublications(failure: .offline), offline: offline)
        #expect(
            try await repository.publication(StubPublications.reference).title
                == StubPublications.sample.title)
        #expect(try await repository.comments(of: StubPublications.reference).count == 1)
        let other = PublicationReference(username: "x", slug: "y")
        await #expect(throws: TablyError.offline) { try await repository.publication(other) }
    }
}
