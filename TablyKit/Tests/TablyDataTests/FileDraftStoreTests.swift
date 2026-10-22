import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct FileDraftStoreTests {
    private func store() -> FileDraftStore {
        FileDraftStore(
            folder: FileManager.default.temporaryDirectory.appending(
                path: UUID().uuidString, directoryHint: .isDirectory))
    }

    @Test func aLocalDraftSurvivesAndAnEmptyOneLeaves() async {
        let drafts = store()
        let draft = LocalDraft(title: "Oi", body: "Texto", updatedAt: .now)
        await drafts.save(draft, for: "post")
        #expect(await drafts.draft(for: "post")?.body == "Texto")
        await drafts.save(LocalDraft(updatedAt: .now), for: "post")
        #expect(await drafts.draft(for: "post") == nil)
    }

    @Test func sentDraftsKeepOnePerPostNewestFirst() async {
        let drafts = store()
        let first = PublicationReference(username: "ana", slug: "um")
        let second = PublicationReference(username: "ana", slug: "dois")
        let old = Date(timeIntervalSince1970: 1)
        let new = Date(timeIntervalSince1970: 2)
        await drafts.saveSent(
            SentDraft(reference: first, title: "Um", body: "a", sourceURL: "", savedAt: old))
        await drafts.saveSent(
            SentDraft(reference: second, title: "Dois", body: "b", sourceURL: "", savedAt: new))
        await drafts.saveSent(
            SentDraft(reference: first, title: "Um!", body: "a", sourceURL: "", savedAt: old))
        #expect(await drafts.sentDrafts().map(\.title) == ["Dois", "Um!"])
        await drafts.removeSent(second)
        #expect(await drafts.sentDrafts().map(\.reference) == [first])
    }
}
