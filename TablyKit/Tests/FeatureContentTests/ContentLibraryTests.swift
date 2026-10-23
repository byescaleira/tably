import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

@MainActor
struct ContentLibraryTests {
    private func model(store: MemoryLibraryStore) async throws -> (ContentModel, LibraryState) {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([StubContent.comment("a", by: "ana")]))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: "leitora")
        let session = SessionModel(repositories: repositories)
        await session.apply(.signedIn)
        let library = LibraryState(store: store)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session,
            library: library)
        await content.start()
        return (content, library)
    }

    @Test func openingAPostRecordsItAsRead() async throws {
        let store = MemoryLibraryStore()
        let (content, _) = try await model(store: store)
        #expect(await store.reads().map(\.reference) == [StubContent.reference])
        #expect(content.takeRestoredProgress() == nil)
    }

    @Test func aPostStartedBeforeReopensWhereItStopped() async throws {
        let store = MemoryLibraryStore()
        let first = try await model(store: store).0
        await first.readingProgressChanged(0.5, force: true)
        let (again, _) = try await model(store: store)
        #expect(again.takeRestoredProgress() == 0.5)
        #expect(again.takeRestoredProgress() == nil)
    }

    @Test func likingFromThePost() async throws {
        let (content, library) = try await model(store: MemoryLibraryStore())
        #expect(content.canLike)
        await content.toggleLike()
        #expect(content.isLiked)
        #expect(library.isLiked(StubContent.reference))
        #expect(content.likeTitle == String(appLocalized: "Unlike"))
    }

    @Test func anAcceptedVoteJoinsRated() async throws {
        let store = MemoryLibraryStore()
        let (content, _) = try await model(store: store)
        await content.vote(on: "1", .up)
        #expect(await store.votes(owner: "9").map(\.direction) == [.up])
    }
}
