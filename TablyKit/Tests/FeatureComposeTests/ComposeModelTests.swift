import FeatureCore
import Foundation
import Synchronization
import TablyData
import TablyDomain
import Testing

@testable import FeatureCompose

final class StubPublisher: PublicationRepository {
    private let state = Mutex(
        (
            drafts: [PublicationDraft](), edits: [PublicationReference](),
            deleted: [PublicationReference](), fails: false
        ))

    var drafts: [PublicationDraft] { state.withLock { $0.drafts } }

    var edits: [PublicationReference] { state.withLock { $0.edits } }

    var deleted: [PublicationReference] { state.withLock { $0.deleted } }

    func fail() {
        state.withLock { $0.fails = true }
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        let fails = state.withLock { state in
            state.drafts.append(draft)
            return state.fails
        }
        if fails { throw TablyError.offline }
        return Self.saved(draft, as: PublicationReference(username: "leitora", slug: "c-new"))
    }

    static func saved(_ draft: PublicationDraft, as reference: PublicationReference) -> Publication
    {
        var content = Publication(id: "new", reference: reference)
        content.parentID = draft.parentID
        content.title = draft.isComment ? nil : draft.trimmedTitle
        content.body = draft.trimmedBody
        return content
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
        state.withLock { state in
            state.edits.append(reference)
            state.drafts.append(draft)
        }
        return Self.saved(draft, as: reference)
    }

    func delete(_ reference: PublicationReference) async throws {
        state.withLock { $0.deleted.append(reference) }
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

@MainActor
struct ComposeModelTests {
    private let target = ComposeTarget.reply(parentID: "p1", author: "filipe")

    private func model(
        _ target: ComposeTarget? = nil, drafts: (any DraftStore)? = nil
    ) throws -> (ComposeModel, StubPublisher, SessionModel, any DraftStore) {
        let publisher = StubPublisher()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = publisher
        if let drafts { repositories.drafts = drafts }
        let session = SessionModel(repositories: repositories)
        let compose = ComposeModel(
            target: target ?? self.target, repositories: repositories, session: session)
        return (compose, publisher, session, repositories.drafts)
    }

    @Test func aPostNeedsATitleAndAValidSource() throws {
        let (post, _, _, _) = try model(.newPost)
        #expect(post.isPost)
        post.body = "Texto"
        #expect(!post.canSend)
        post.title = "Como aprendi Swift"
        #expect(post.canSend)
        post.sourceURL = "github.com"
        #expect(!post.canSend)
        #expect(post.sourceError != nil)
        post.sourceURL = "https://github.com/apple/swift"
        #expect(post.canSend)
        post.title = String(repeating: "a", count: PublicationDraft.titleLimit + 1)
        #expect(post.titleError != nil)
        #expect(post.screenTitle == String(appLocalized: "New Post"))
    }

    @Test func returnInTheTitleMovesToTheSource() throws {
        let (post, _, _, _) = try model(.newPost)
        #expect(post.initialFocus == .title)
        post.title = "Como aprendi\nSwift"
        #expect(post.title == "Como aprendi Swift")
        #expect(post.requestedFocus == .source)
        #expect(post.textKey == ["Como aprendi Swift", "", ""])
    }

    @Test func publishingAPostOpensItAndClearsTheDraft() async throws {
        let (post, publisher, session, drafts) = try model(.newPost)
        await post.start()
        post.title = "Como aprendi Swift"
        post.body = "Texto"
        await post.saveDraft()
        await post.send()
        #expect(publisher.drafts.first?.status == .published)
        #expect(publisher.drafts.first?.trimmedTitle == "Como aprendi Swift")
        #expect(post.isSent)
        #expect(
            session.publishedRoute
                == .publication(PublicationReference(username: "leitora", slug: "c-new")))
        #expect(await drafts.draft(for: ComposeTarget.newPost.draftKey) == nil)
    }

    @Test func aTabNewsDraftIsListedAndPublishedLater() async throws {
        let (post, publisher, session, drafts) = try model(.newPost)
        await post.start()
        post.title = "Rascunho"
        post.body = "Ainda não"
        await post.saveToTabNews()
        #expect(publisher.drafts.first?.status == .draft)
        #expect(session.lastPublished == nil)
        let sent = await drafts.sentDrafts()
        #expect(sent.map(\.title) == ["Rascunho"])
        let reference = try #require(sent.first?.reference)
        let (editor, editPublisher, editSession, _) = try model(.edit(reference), drafts: drafts)
        await editor.start()
        #expect(editor.isTabNewsDraft)
        #expect(editor.title == "Rascunho")
        #expect(editor.screenTitle == String(appLocalized: "TabNews Draft"))
        editor.body = "Agora sim"
        await editor.send()
        #expect(editPublisher.edits == [reference])
        #expect(editPublisher.drafts.last?.status == .published)
        #expect(editSession.publishedRoute == .publication(reference))
        #expect(await drafts.sentDrafts().isEmpty)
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
        #expect(compose.screenTitle == String(appLocalized: "Reply"))
        #expect(compose.context == String(appLocalized: "Replying to @\("filipe")"))
        #expect(ComposeTarget.newPost.draftKey != target.draftKey)
    }
}
