import FeatureCore
import Foundation
import Synchronization
import TablyData
import TablyDomain

@testable import FeatureCompose

final class StubPublisher: PublicationRepository {
    private let state = Mutex(
        (
            drafts: [PublicationDraft](), edits: [PublicationReference](),
            deleted: [PublicationReference](), fails: false, deleteError: TablyError?.none
        ))

    var drafts: [PublicationDraft] { state.withLock { $0.drafts } }

    var edits: [PublicationReference] { state.withLock { $0.edits } }

    var deleted: [PublicationReference] { state.withLock { $0.deleted } }

    func fail() {
        state.withLock { $0.fails = true }
    }

    func recover() {
        state.withLock { $0.fails = false }
    }

    func failDeleting(with error: TablyError) {
        state.withLock { $0.deleteError = error }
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
        if state.withLock({ $0.fails }) { throw TablyError.offline }
        var content = Publication(id: "own", reference: reference)
        content.parentID = reference.slug.hasPrefix("c-") ? "p1" : nil
        content.title = "Título original"
        content.body = "Texto original"
        content.sourceURL = URL(string: "https://tabnews.com.br")
        return content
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
        let error = state.withLock { state in
            state.deleted.append(reference)
            return state.deleteError
        }
        if let error { throw error }
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

struct StubAccount: AccountRepository {
    let person: Person

    func sessionStates() async -> AsyncStream<SessionState> {
        AsyncStream { $0.yield(.signedIn) }
    }

    func currentAccount() async throws -> Account? { Account(person: person) }

    func signIn(email: String, password: String) async throws -> Account {
        throw TablyError.onSave
    }

    func signOut() async throws {}

    func signUp(username: String, email: String, password: String) async throws {}

    func activate(token: String) async throws {}

    func confirmEmail(token: String) async throws {}

    func requestPasswordReset(email: String) async throws {}

    func resetPassword(token: String, password: String) async throws {}

    func updateProfile(_ changes: ProfileChanges) async throws -> Account {
        throw TablyError.onSave
    }
}

@MainActor
func makeCompose(
    _ target: ComposeTarget, drafts: (any DraftStore)? = nil, account: Person? = nil
) throws -> (ComposeModel, StubPublisher, SessionModel, any DraftStore) {
    let publisher = StubPublisher()
    var repositories = try TablyDatabase.open(inMemory: true).repositories
    repositories.publications = publisher
    if let drafts { repositories.drafts = drafts }
    if let account { repositories.account = StubAccount(person: account) }
    let session = SessionModel(repositories: repositories)
    let compose = ComposeModel(target: target, repositories: repositories, session: session)
    return (compose, publisher, session, repositories.drafts)
}
