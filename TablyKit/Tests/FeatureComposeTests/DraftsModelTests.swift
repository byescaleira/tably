import FeatureCore
import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureCompose

@MainActor
struct DraftsModelTests {
    private let reference = PublicationReference(username: "leitora", slug: "rascunho")

    private func model() async throws -> (DraftsModel, StubPublisher, any DraftStore) {
        let publisher = StubPublisher()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = publisher
        await repositories.drafts.saveSent(
            SentDraft(
                reference: reference, title: "", body: "Texto", sourceURL: "", savedAt: .now))
        return (DraftsModel(repositories: repositories), publisher, repositories.drafts)
    }

    @Test func listsTheDraftsSavedFromTheApp() async throws {
        let (drafts, _, _) = try await model()
        #expect(!drafts.isEmpty)
        await drafts.load()
        #expect(drafts.drafts.map(\.reference) == [reference])
        #expect(drafts.displayTitle(of: drafts.drafts[0]) == String(appLocalized: "Untitled"))
        #expect(drafts.target(of: drafts.drafts[0]) == .edit(reference))
    }

    @Test func deletingAsksFirstAndRemovesItFromTabNews() async throws {
        let (drafts, publisher, store) = try await model()
        await drafts.load()
        drafts.confirmDeletion(of: drafts.drafts[0])
        #expect(drafts.isConfirmingDeletion)
        await drafts.deletePending()
        #expect(publisher.deleted == [reference])
        #expect(await store.sentDrafts().isEmpty)
        #expect(drafts.isEmpty)
    }
}
