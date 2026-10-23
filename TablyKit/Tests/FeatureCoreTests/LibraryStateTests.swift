import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import FeatureCore

final class TestTime: Sendable {
    private let storage: Mutex<Date>

    init(_ date: Date) {
        storage = Mutex(date)
    }

    var now: Date { storage.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        storage.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

@MainActor
struct LibraryStateTests {
    private let time = TestTime(Date(timeIntervalSince1970: 1_792_587_605))

    private func post(_ slug: String, isComment: Bool = false) -> Publication {
        var publication = Publication(
            id: slug, reference: PublicationReference(username: "filipe", slug: slug))
        publication.parentID = isComment ? "root" : nil
        return publication
    }

    private func state(_ store: MemoryLibraryStore = MemoryLibraryStore()) -> LibraryState {
        LibraryState(store: store) { [time] in time.now }
    }

    @Test func likingTogglesAndSurvivesARestart() async {
        let store = MemoryLibraryStore()
        let library = state(store)
        await library.toggleLike(post("a"))
        #expect(library.isLiked(post("a").reference))
        #expect(library.revision == 1)
        let restarted = state(store)
        await restarted.load()
        #expect(restarted.isLiked(post("a").reference))
        await restarted.toggleLike(post("a"))
        #expect(!restarted.isLiked(post("a").reference))
        #expect(await store.likes().isEmpty)
    }

    @Test func openingAPostAgainOffersWhereItStopped() async {
        let library = state()
        #expect(await library.recordOpen(post("a")) == nil)
        await library.recordProgress(0.4, of: post("a"))
        time.advance(by: 60)
        #expect(await library.recordOpen(post("a")) == 0.4)
        await library.recordProgress(0.95, of: post("a"), force: true)
        #expect(await library.recordOpen(post("a")) == nil)
        #expect(await library.continuing().isEmpty)
    }

    @Test func progressIsSavedAtMostEveryTwoSecondsAndNeverGoesBack() async {
        let store = MemoryLibraryStore()
        let library = state(store)
        _ = await library.recordOpen(post("a"))
        await library.recordProgress(0.3, of: post("a"))
        await library.recordProgress(0.5, of: post("a"))
        #expect(await store.read(post("a").reference)?.progress == 0.3)
        time.advance(by: LibraryState.progressInterval)
        await library.recordProgress(0.2, of: post("a"))
        #expect(await store.read(post("a").reference)?.progress == 0.3)
        await library.recordProgress(0.6, of: post("a"), force: true)
        #expect(await store.read(post("a").reference)?.progress == 0.6)
    }

    @Test func commentsAreNotRecordedAsReads() async {
        let store = MemoryLibraryStore()
        let library = state(store)
        #expect(await library.recordOpen(post("c", isComment: true)) == nil)
        await library.recordProgress(0.5, of: post("c", isComment: true), force: true)
        #expect(await store.reads().isEmpty)
    }

    @Test func votesAreRecordedForTheAccount() async {
        let store = MemoryLibraryStore()
        let library = state(store)
        await library.recordVote(.up, on: post("a"), owner: "1")
        #expect(await library.votes(owner: "1").map(\.direction) == [.up])
        #expect(await library.votes(owner: "2").isEmpty)
    }
}
