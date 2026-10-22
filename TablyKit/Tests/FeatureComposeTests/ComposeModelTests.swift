import FeatureCore
import Foundation
import Synchronization
import TablyData
import TablyDomain
import Testing

@testable import FeatureCompose

final class StubPublisher: PublicationRepository {
    private let state = Mutex((drafts: [PublicationDraft](), fails: false))

    var drafts: [PublicationDraft] { state.withLock { $0.drafts } }

    func fail() {
        state.withLock { $0.fails = true }
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        let fails = state.withLock { state in
            state.drafts.append(draft)
            return state.fails
        }
        if fails { throw TablyError.offline }
        var comment = Publication(
            id: "new", reference: PublicationReference(username: "leitora", slug: "c-new"))
        comment.parentID = draft.parentID
        comment.body = draft.trimmedBody
        return comment
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> { throw TablyError.onFetch }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        throw TablyError.onFetch
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] { [] }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        throw TablyError.onFetch
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.onFetch
    }

    func delete(_ reference: PublicationReference) async throws {}

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

@MainActor
struct ComposeModelTests {
    private let target = ComposeTarget.reply(parentID: "p1", author: "filipe")

    private func model() throws -> (ComposeModel, StubPublisher, SessionModel, any DraftStore) {
        let publisher = StubPublisher()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = publisher
        let session = SessionModel(repositories: repositories)
        let compose = ComposeModel(target: target, repositories: repositories, session: session)
        return (compose, publisher, session, repositories.drafts)
    }

    @Test func aReplyNeedsTextWithinTheLimit() throws {
        let (compose, _, _, _) = try model()
        #expect(!compose.canSend)
        compose.body = "   "
        #expect(!compose.canSend)
        compose.body = "Concordo!"
        #expect(compose.canSend)
        compose.body = String(repeating: "a", count: PublicationDraft.bodyLimit + 1)
        #expect(!compose.canSend)
        #expect(compose.isBodyTooLong)
        #expect(compose.counter != nil)
        #expect(compose.errorMessage != nil)
    }

    @Test func theDraftComesBackAndLeavesWhenDiscarded() async throws {
        let (first, _, _, drafts) = try model()
        await first.start()
        first.body = "Rascunho em andamento"
        await first.saveDraft()
        #expect(first.hasSavedDraft)
        let publisher = StubPublisher()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = publisher
        repositories.drafts = drafts
        let second = ComposeModel(target: target, repositories: repositories)
        await second.start()
        #expect(second.body == "Rascunho em andamento")
        #expect(second.preview != nil)
        await second.discard()
        #expect(second.body.isEmpty)
        #expect(await drafts.draft(for: target.draftKey) == nil)
    }

    @Test func sendingPublishesTheReplyAndClearsTheDraft() async throws {
        let (compose, publisher, session, drafts) = try model()
        await compose.start()
        compose.body = "  Ótimo post!  "
        await compose.saveDraft()
        await compose.send()
        #expect(publisher.drafts.first?.parentID == "p1")
        #expect(publisher.drafts.first?.trimmedBody == "Ótimo post!")
        #expect(compose.isSent)
        #expect(session.lastPublished?.id == "new")
        #expect(await drafts.draft(for: target.draftKey) == nil)
    }

    @Test func aFailedSendKeepsTheTextAndSaysWhy() async throws {
        let (compose, publisher, session, _) = try model()
        publisher.fail()
        compose.body = "Ótimo post!"
        await compose.send()
        #expect(!compose.isSent)
        #expect(compose.body == "Ótimo post!")
        #expect(compose.errorMessage == TablyError.offline.errorDescription)
        #expect(session.lastPublished == nil)
    }

    @Test func theTitleSaysWhoIsBeingAnswered() throws {
        let (compose, _, _, _) = try model()
        #expect(compose.title == String(appLocalized: "Reply"))
        #expect(compose.context == String(appLocalized: "Replying to @\("filipe")"))
        #expect(ComposeTarget.newPost.draftKey != target.draftKey)
    }
}
