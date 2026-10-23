import FeatureCore
import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureCompose

@MainActor
struct PublishModelTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func session(
        _ store: MemoryDraftStore, account: Person? = nil
    ) async throws -> (SessionModel, Repositories) {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = StubPublisher()
        repositories.drafts = store
        if let account { repositories.account = StubAccount(person: account) }
        let session = SessionModel(repositories: repositories)
        if account != nil { await session.apply(.signedIn) }
        return (session, repositories)
    }

    @Test func listsOnlyTheDraftsOfTheAccountWithWhatTheyAre() async throws {
        let store = MemoryDraftStore()
        await store.save(
            LocalDraft(
                title: "Meu post", updatedAt: now, key: "1/post", target: .newPost),
            for: "1/post")
        await store.save(
            LocalDraft(
                body: "Concordo com **tudo**", updatedAt: now.addingTimeInterval(-60),
                key: "1/reply-a", target: .reply(parentID: "a", author: "ana")),
            for: "1/reply-a")
        await store.save(
            LocalDraft(title: "Dela", updatedAt: now, key: "2/post", target: .newPost),
            for: "2/post")
        await store.save(LocalDraft(title: "Antigo", updatedAt: now), for: "1/old")
        let (session, repositories) = try await session(
            store, account: Person(id: "1", username: "leitora"))
        let publish = PublishModel(repositories: repositories, session: session) { [now] in now }
        await publish.load()
        #expect(publish.drafts.map(\.key) == ["1/post", "1/reply-a"])
        #expect(publish.displayTitle(of: publish.drafts[1]) == "Concordo com tudo")
        #expect(
            publish.details(of: publish.drafts[1]).hasPrefix(
                String(appLocalized: "Reply to \("ana")")))
        #expect(publish.target(of: publish.drafts[1]) == .reply(parentID: "a", author: "ana"))
    }

    @Test func withoutAnAccountTheDraftsWrittenSignedOutShow() async throws {
        let store = MemoryDraftStore()
        await store.save(
            LocalDraft(title: "Sem conta", updatedAt: now, key: "/post", target: .newPost),
            for: "/post")
        await store.save(
            LocalDraft(title: "Com conta", updatedAt: now, key: "1/post", target: .newPost),
            for: "1/post")
        let (session, repositories) = try await session(store)
        let publish = PublishModel(repositories: repositories, session: session)
        await publish.load()
        #expect(!publish.isSignedIn)
        #expect(publish.drafts.map(\.key) == ["/post"])
    }

    @Test func discardingAsksFirstAndThenDeletes() async throws {
        let store = MemoryDraftStore()
        await store.save(
            LocalDraft(title: "Meu post", updatedAt: now, key: "/post", target: .newPost),
            for: "/post")
        let (session, repositories) = try await session(store)
        let publish = PublishModel(repositories: repositories, session: session)
        await publish.load()
        publish.confirmDiscard(of: publish.drafts[0])
        #expect(publish.isConfirmingDiscard)
        await publish.discardPending()
        #expect(!publish.isConfirmingDiscard)
        #expect(publish.drafts.isEmpty)
        #expect(await store.draft(for: "/post") == nil)
    }

    @Test func aSavedDraftRemembersItsTarget() async throws {
        let store = MemoryDraftStore()
        let (session, repositories) = try await session(store)
        let compose = ComposeModel(target: .newPost, repositories: repositories, session: session)
        await compose.start()
        compose.title = "Rascunho"
        await compose.saveDraft()
        let saved = try #require(await store.localDrafts().first)
        #expect(saved.key == "/post")
        #expect(saved.target == .newPost)
    }
}
