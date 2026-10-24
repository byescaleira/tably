import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

struct SignedInAccount: AccountRepository {
    let username: String

    func sessionStates() async -> AsyncStream<SessionState> {
        AsyncStream { $0.yield(.signedIn) }
    }

    func currentAccount() async throws -> Account? {
        Account(person: Person(id: "9", username: username))
    }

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
struct ContentVoteTests {
    private func model(
        username: String = "leitora", signedIn: Bool = true,
        comments: [CommentNode] = [StubContent.comment("a", by: "ana")]
    ) async throws -> (ContentModel, SessionModel, Calls) {
        let stub = StubContent(
            result: .success(StubContent.post()), commentsResult: .success(comments))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: username)
        let session = SessionModel(repositories: repositories)
        await session.apply(signedIn ? .signedIn : .signedOut)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session)
        await content.start()
        return (content, session, stub.calls)
    }

    @Test func aVoteShowsAtOnceAndKeepsTheNewTotals() async throws {
        let (content, _, calls) = try await model()
        #expect(content.canVote(on: "1"))
        #expect(content.tabcoins(of: "1") == 12)
        await content.vote(on: "1", .up)
        #expect(calls.votes == 1)
        #expect(content.tabcoins(of: "1") == 20)
        #expect(content.voteErrorText(on: "1") == nil)
        #expect(!content.isSendingVote(on: "1"))
        #expect(content.celebrations == 1)
        #expect(content.celebratedID == "1")
    }

    @Test func aRefusedVoteGoesBackAndSaysWhy() async throws {
        let (content, _, calls) = try await model()
        calls.refuseVotes()
        await content.vote(on: "a", .down)
        #expect(content.tabcoins(of: "a") == 1)
        #expect(content.voteErrorText(on: "a") == TablyError.voteLimit.errorDescription)
        #expect(content.celebrations == 0)
    }

    @Test func aCancelledVoteGoesBackWithoutAnError() async throws {
        let (content, _, calls) = try await model()
        calls.cancelVotes()
        await content.vote(on: "1", .up)
        #expect(content.tabcoins(of: "1") == 12)
        #expect(content.voteErrorText(on: "1") == nil)
    }

    @Test func theOptimisticTotalsMoveOneStep() {
        let totals = TabcoinTotals(balance: 5, credit: 6, debit: -1)
        #expect(
            ContentModel.optimistic(totals, .up) == TabcoinTotals(balance: 6, credit: 7, debit: -1))
        #expect(
            ContentModel.optimistic(totals, .down)
                == TabcoinTotals(balance: 4, credit: 6, debit: -2))
    }

    @Test func withoutAnAccountTheVoteWaitsForSignIn() async throws {
        let (content, session, calls) = try await model(signedIn: false)
        #expect(content.canVote(on: "1"))
        await content.vote(on: "1", .up)
        #expect(content.accountRequest == 1)
        #expect(calls.votes == 0)
        await session.apply(.signedIn)
        await content.resumePendingAction()
        #expect(calls.votes == 1)
        #expect(content.tabcoins(of: "1") == 20)
    }

    @Test func closingSignInWithoutAnAccountDropsTheVote() async throws {
        let (content, session, calls) = try await model(signedIn: false)
        await content.vote(on: "1", .up)
        #expect(content.hasPendingAction)
        content.cancelPendingAction()
        await session.apply(.signedIn)
        await content.resumePendingAction()
        #expect(calls.votes == 0)
        #expect(content.tabcoins(of: "1") == 12)
    }

    @Test func theCountAndDirectionsReadTheSameEverywhere() async throws {
        let (content, _, _) = try await model()
        #expect(content.tabcoinsCountText(on: "1", isCompact: true) == "12")
        #expect(
            content.tabcoinsCountText(on: "1", isCompact: false) == content.tabcoinsText(on: "1"))
        #expect(content.votablePostID == "1")
        #expect(VoteDirection.up.symbol == "arrowtriangle.up")
        #expect(VoteDirection.down.title == String(appLocalized: "Rate Down"))
    }

    @Test func yourOwnContentShowsOnlyTheBalance() async throws {
        let (content, _, calls) = try await model(username: "filipe")
        #expect(!content.canVote(on: "1"))
        #expect(content.canVote(on: "a"))
        await content.vote(on: "1", .up)
        #expect(calls.votes == 0)
    }

    @Test func theFirstVoteWaitsForTheTerms() async throws {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([StubContent.comment("a", by: "ana")]))
        var repositories = try stub.repositories()
        repositories.account = SignedInAccount(username: "leitora")
        let session = SessionModel(repositories: repositories)
        await session.apply(.signedIn)
        let terms = ParticipationTerms(
            defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
        let content = ContentModel(
            reference: StubContent.reference, repositories: repositories, session: session,
            terms: terms)
        await content.start()
        await content.vote(on: "1", .up)
        #expect(stub.calls.votes == 0)
        #expect(terms.isAsking)
        terms.accept()
        terms.finish()
        for _ in 0..<1_000 where content.tabcoins(of: "1") != 20 { await Task.yield() }
        #expect(stub.calls.votes == 1)
        #expect(content.tabcoins(of: "1") == 20)
    }

    @Test func blockedPeopleHaveTheirCommentsHiddenAndThePostNoticed() async throws {
        let library = LibraryState(store: MemoryLibraryStore())
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([
                StubContent.comment("a", by: "ana", replies: [StubContent.comment("b", by: "bia")])
            ]))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories(),
            library: library)
        await content.load()
        await content.loadComments()
        #expect(content.canBlock("ana"))
        content.block("ana")
        await library.blockConfirmed()
        let rows = content.commentRows(maximumIndent: ContentModel.maximumIndent)
        #expect(rows.map(\.isBlocked) == [true, false])
        #expect(rows[0].authorText == "Comment from a blocked person")
        #expect(content.document(of: rows[0]) == nil)
        #expect(content.speechComments.map(\.author) == ["bia"])
        #expect(content.safetyNotice == nil)
        await content.hidePost()
        #expect(content.safetyNotice == .hidden)
        await content.liftSafetyNotice()
        #expect(content.safetyNotice == nil)
        library.askToBlock(StubContent.reference.username)
        await library.blockConfirmed()
        #expect(content.safetyNotice == .blocked(StubContent.reference.username))
        #expect(content.safetyNoticeAction == "Unblock")
    }
}
