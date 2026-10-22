import FeatureCore
import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureCompose

@MainActor
struct ComposeEditTests {
    private func model(
        _ target: ComposeTarget, drafts: (any DraftStore)? = nil, account: Person? = nil
    ) throws -> (ComposeModel, StubPublisher, SessionModel, any DraftStore) {
        try makeCompose(target, drafts: drafts, account: account)
    }

    @Test func editingAPublishedPostStartsFromItAndSavesInPlace() async throws {
        let reference = PublicationReference(username: "leitora", slug: "meu-post")
        let (editor, publisher, session, _) = try model(.edit(reference))
        await editor.start()
        #expect(editor.isEditingPublished)
        #expect(editor.isPost)
        #expect(editor.title == "Título original")
        #expect(editor.sourceURL == "https://tabnews.com.br")
        #expect(!editor.canSaveToTabNews)
        #expect(editor.sendTitle == String(appLocalized: "Save"))
        #expect(editor.screenTitle == String(appLocalized: "Edit Post"))
        editor.body = "Texto novo"
        await editor.send()
        #expect(publisher.edits == [reference])
        #expect(publisher.drafts.last?.status == .published)
        #expect(session.lastEdited?.body == "Texto novo")
        #expect(session.publishedRoute == nil)
        #expect(editor.isSent)
    }

    @Test func anEditThatCannotLoadTheOriginalOffersAnotherTry() async throws {
        let reference = PublicationReference(username: "leitora", slug: "meu-post")
        let (editor, publisher, _, _) = try model(.edit(reference))
        publisher.fail()
        await editor.start()
        #expect(editor.isOriginalMissing)
        #expect(!editor.canSend)
        #expect(!editor.showsTabNewsDraft)
        #expect(editor.loadFailureMessage == TablyError.offline.errorDescription)
        publisher.recover()
        await editor.retryOriginal()
        #expect(!editor.isOriginalMissing)
        #expect(editor.title == "Título original")
        #expect(editor.canSend)
    }

    @Test func aSentPostDoesNotComeBackAsALocalDraft() async throws {
        let (post, _, _, drafts) = try model(.newPost)
        await post.start()
        post.title = "Rascunho"
        post.body = "Ainda não"
        await post.saveToTabNews()
        await post.saveDraft()
        #expect(await drafts.draft(for: post.localKey) == nil)
        #expect(!post.hasSavedDraft)
    }

    @Test func discardingAnEditGoesBackToThePublishedText() async throws {
        let reference = PublicationReference(username: "leitora", slug: "meu-post")
        let (editor, _, _, drafts) = try model(.edit(reference))
        await editor.start()
        editor.body = "Mudei"
        await editor.saveDraft()
        #expect(editor.hasSavedDraft)
        editor.body = "Texto original"
        await editor.saveDraft()
        #expect(!editor.hasSavedDraft)
        #expect(await drafts.draft(for: editor.localKey) == nil)
        editor.body = "Mudei de novo"
        await editor.saveDraft()
        await editor.discard()
        #expect(editor.title == "Título original")
        #expect(editor.body == "Texto original")
        #expect(editor.canSend)
    }

    @Test func editingACommentKeepsItAComment() async throws {
        let reference = PublicationReference(username: "leitora", slug: "c-resposta")
        let (editor, publisher, session, _) = try model(.edit(reference, isComment: true))
        #expect(!editor.isPost)
        #expect(editor.screenTitle == String(appLocalized: "Edit Comment"))
        await editor.start()
        #expect(!editor.showsPostFields)
        #expect(!editor.showsTabNewsDraft)
        #expect(editor.draft().parentID == "p1")
        #expect(editor.draft().title.isEmpty)
        editor.body = "Corrigido"
        await editor.send()
        #expect(publisher.drafts.last?.isComment == true)
        #expect(session.lastEdited?.body == "Corrigido")
    }

    @Test func localDraftsBelongToTheAccount() async throws {
        let store = MemoryDraftStore()
        let (ana, _, anaSession, _) = try model(
            .newPost, drafts: store, account: Person(id: "1", username: "ana"))
        await anaSession.apply(.signedIn)
        await ana.start()
        ana.title = "Da Ana"
        await ana.saveDraft()
        let (bia, _, biaSession, _) = try model(
            .newPost, drafts: store, account: Person(id: "2", username: "bia"))
        await biaSession.apply(.signedIn)
        await bia.start()
        #expect(bia.title.isEmpty)
        #expect(!bia.hasSavedDraft)
        #expect(ana.localKey == "1/post")
        #expect(await store.draft(for: "1/post")?.title == "Da Ana")
    }

    @Test func aRetriedEditKeepsTheLocalDraft() async throws {
        let store = MemoryDraftStore()
        let reference = PublicationReference(username: "leitora", slug: "meu-post")
        let (first, _, _, _) = try model(.edit(reference), drafts: store)
        await first.start()
        first.body = "Minha mudança"
        await first.saveDraft()
        let (editor, publisher, _, _) = try model(.edit(reference), drafts: store)
        publisher.fail()
        await editor.start()
        #expect(editor.loadFailure != nil)
        publisher.recover()
        await editor.retryOriginal()
        #expect(editor.body == "Minha mudança")
        await editor.saveDraft()
        #expect(await store.draft(for: editor.localKey) != nil)
    }

    @Test func aFailedSendKeepsTheTextOnTheDevice() async throws {
        let (post, publisher, _, drafts) = try model(.newPost)
        await post.start()
        post.title = "Título"
        post.body = "Texto"
        publisher.fail()
        await post.send()
        #expect(post.problem == .offline)
        #expect(await drafts.draft(for: post.localKey)?.body == "Texto")
    }
}
