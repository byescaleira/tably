import Foundation
import Testing

@testable import TablyDomain

struct ReadingProgressTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func record(_ slug: String, progress: Double, daysAgo: Double) -> ReadingRecord {
        ReadingRecord(
            publication: Publication(
                id: slug, reference: PublicationReference(username: "filipe", slug: slug)),
            openedAt: now.addingTimeInterval(-daysAgo * 86_400), progress: progress)
    }

    @Test func continuingIsWhatWasStartedThisWeekAndNotFinished() {
        let reads = [
            record("barely", progress: 0.05, daysAgo: 1),
            record("middle", progress: 0.5, daysAgo: 2),
            record("finished", progress: 0.95, daysAgo: 1),
            record("old", progress: 0.4, daysAgo: 8),
            record("recent", progress: 0.3, daysAgo: 0.5),
        ]
        let continuing = ReadingProgress.continuing(reads, now: now)
        #expect(continuing.map(\.reference.slug) == ["recent", "middle"])
    }

    @Test func progressStaysBetweenZeroAndOne() {
        #expect(record("a", progress: 1.4, daysAgo: 0).progress == 1)
        #expect(record("a", progress: -1, daysAgo: 0).progress == 0)
        #expect(ReadingProgress.isInProgress(0.1))
        #expect(!ReadingProgress.isInProgress(0.9))
    }

    @Test func whatShowsOnOpeningAlreadyCounts() {
        let layout = ReadingLayout(bodyTop: 400, bodyHeight: 1_000, offset: 0, visibleHeight: 800)
        #expect(layout.isMeasured)
        #expect(layout.progress == 0.4)
    }

    @Test func progressStopsAtTheEdges() {
        #expect(ReadingLayout(bodyTop: 900, bodyHeight: 1_000, visibleHeight: 800).progress == 0)
        #expect(ReadingLayout(bodyTop: -500, bodyHeight: 1_000, visibleHeight: 800).progress == 1)
        #expect(ReadingLayout().progress == 0)
        #expect(!ReadingLayout(bodyTop: 10, bodyHeight: 0, visibleHeight: 800).isMeasured)
    }

    @Test func reopeningScrollsTheStoppingPointToTheBottomOfTheScreen() {
        let layout = ReadingLayout(bodyTop: 400, bodyHeight: 1_000, offset: 0, visibleHeight: 800)
        #expect(layout.restoreOffset(for: 0.6) == 200)
        #expect(layout.restoreOffset(for: 0.1) == 0)
        let moved = ReadingLayout(bodyTop: 100, bodyHeight: 1_000, offset: 300, visibleHeight: 800)
        #expect(moved.restoreOffset(for: 0.6) == 200)
    }

    @Test func recordingAReadKeepsTheBestProgress() async {
        let store = MemoryLibraryStore()
        let publication = Publication(
            id: "a", reference: PublicationReference(username: "filipe", slug: "a"))
        _ = await store.recordRead(publication, openedAt: now, progress: 0.5)
        let reopened = await store.recordRead(
            publication, openedAt: now.addingTimeInterval(60), progress: 0)
        #expect(reopened.progress == 0.5)
        #expect(reopened.openedAt == now.addingTimeInterval(60))
        let scrolled = await store.recordRead(publication, openedAt: nil, progress: 0.3)
        #expect(scrolled.progress == 0.5)
        #expect(scrolled.openedAt == now.addingTimeInterval(60))
    }

    @Test func aDraftSavedBeforeTheKeyStillOpens() throws {
        let json = Data(#"{"title":"Velho","body":"Texto","sourceURL":"","updatedAt":0}"#.utf8)
        let draft = try JSONDecoder().decode(LocalDraft.self, from: json)
        #expect(draft.title == "Velho")
        #expect(draft.key == nil)
        #expect(draft.target == nil)
    }

    @Test func theKeyIsTheUserAndTheSlug() {
        #expect(PublicationReference(username: "filipe", slug: "post").key == "filipe/post")
    }
}
