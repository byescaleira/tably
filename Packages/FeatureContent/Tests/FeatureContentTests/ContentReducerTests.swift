import Testing
import Foundation
import TablyDomain
@testable import FeatureContent

@Suite("ContentReducer", .serialized)
struct ContentReducerTests {

    // MARK: - Fixtures

    private static func content(
        id: String,
        owner: String = "user",
        slug: String? = nil,
        title: String? = "title",
        body: String = "body",
        tabcoins: Int = 1
    ) -> Content {
        Content(
            id: UUID(uuidString: id)!,
            ownerId: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            slug: slug ?? "slug-\(id.suffix(4))",
            title: title,
            body: body,
            status: .published,
            type: .content,
            ownerUsername: owner,
            tabcoins: tabcoins,
            tabcoinsCredit: tabcoins,
            tabcoinsDebit: 0,
            childrenDeepCount: 0,
            createdAt: Date(timeIntervalSince1970: 1_753_016_091),
            updatedAt: Date(timeIntervalSince1970: 1_753_016_500)
        )
    }

    private static func error(_ message: String) -> NebulaError {
        NebulaError(code: .init(domain: "x", code: 1), kind: .unknown, message: message)
    }

    // MARK: - Intent actions

    @Test("load sets loading phase, clears root/children and error")
    func loadSetsLoading() {
        var state = ContentState()
        state.root = Self.content(id: "11111111-1111-1111-1111-111111111111")
        state.children = [Self.content(id: "22222222-2222-2222-2222-222222222222")]
        state.error = Self.error("old")
        ContentReducer.reduce(&state, .load(username: "user", slug: "slug"))
        #expect(state.phase == .loading)
        #expect(state.root == nil)
        #expect(state.children.isEmpty)
        #expect(state.error == nil)
    }

    @Test("vote sets voteInFlight when idle")
    func voteSetsInFlight() {
        var state = ContentState()
        ContentReducer.reduce(&state, .vote(username: "user", slug: "slug", transaction: .credit))
        #expect(state.voteInFlight == true)
    }

    @Test("vote is a no-op when a vote is already in flight")
    func voteGuardedWhileInFlight() {
        var state = ContentState()
        state.voteInFlight = true
        // A second vote intent must not change anything (voteInFlight stays true
        // and no other state flips). The reducer's guard returns early.
        ContentReducer.reduce(&state, .vote(username: "user", slug: "slug", transaction: .debit))
        #expect(state.voteInFlight == true)
    }

    @Test("compose sets submitting phase and clears error")
    func composeSetsSubmitting() {
        var state = ContentState()
        state.error = Self.error("old")
        let body = CreateContentBody(body: "hello")
        ContentReducer.reduce(&state, .compose(body))
        #expect(state.phase == .submitting)
        #expect(state.error == nil)
    }

    @Test("delete sets submitting phase and clears error")
    func deleteSetsSubmitting() {
        var state = ContentState()
        state.error = Self.error("old")
        ContentReducer.reduce(&state, .delete(username: "user", slug: "slug", mode: .delete))
        #expect(state.phase == .submitting)
        #expect(state.error == nil)
    }

    // MARK: - Result actions

    @Test("contentLoaded sets root and transitions to loaded")
    func contentLoadedSetsRoot() {
        var state = ContentState()
        state.phase = .loading
        let root = Self.content(id: "11111111-1111-1111-1111-111111111111", title: "root")
        ContentReducer.reduce(&state, .contentLoaded(root))
        #expect(state.phase == .loaded)
        #expect(state.root?.title == "root")
        #expect(state.error == nil)
    }

    @Test("childrenLoaded sets children and transitions to loaded")
    func childrenLoadedSetsChildren() {
        var state = ContentState()
        state.phase = .loading
        let kids = [
            Self.content(id: "11111111-1111-1111-1111-111111111111", slug: "aaa"),
            Self.content(id: "22222222-2222-2222-2222-222222222222", slug: "bbb"),
        ]
        ContentReducer.reduce(&state, .childrenLoaded(kids))
        #expect(state.phase == .loaded)
        #expect(state.children.count == 2)
        #expect(state.children.map(\.slug) == ["aaa", "bbb"])
        #expect(state.error == nil)
    }

    @Test("voteResult applies new tabcoins to the matching child and clears voteInFlight")
    func voteResultAppliesToChild() {
        var state = ContentState()
        state.voteInFlight = true
        state.root = Self.content(id: "11111111-1111-1111-1111-111111111111", owner: "root", slug: "root-slug", tabcoins: 5)
        state.children = [
            Self.content(id: "22222222-2222-2222-2222-222222222222", owner: "alice", slug: "alice-slug", tabcoins: 2),
            Self.content(id: "33333333-3333-3333-3333-333333333333", owner: "bob", slug: "bob-slug", tabcoins: 0),
        ]
        let result = TabCoinVoteResult(tabcoins: 7, tabcoinsCredit: 7, tabcoinsDebit: 0)
        ContentReducer.reduce(&state, .voteResult(username: "alice", slug: "alice-slug", result))

        #expect(state.voteInFlight == false)
        // The voted child's tabcoins are replaced; the sibling and root are untouched.
        #expect(state.children[0].tabcoins == 7)
        #expect(state.children[1].tabcoins == 0)
        #expect(state.root?.tabcoins == 5)
    }

    @Test("voteResult applies to the root when it matches")
    func voteResultAppliesToRoot() {
        var state = ContentState()
        state.voteInFlight = true
        state.root = Self.content(id: "11111111-1111-1111-1111-111111111111", owner: "root", slug: "root-slug", tabcoins: 1)
        let result = TabCoinVoteResult(tabcoins: 9, tabcoinsCredit: 9, tabcoinsDebit: 0)
        ContentReducer.reduce(&state, .voteResult(username: "root", slug: "root-slug", result))
        #expect(state.root?.tabcoins == 9)
        #expect(state.voteInFlight == false)
    }

    @Test("voteResult is a no-op when no content matches the (username, slug) pair")
    func voteResultNoMatch() {
        var state = ContentState()
        state.voteInFlight = true
        state.children = [Self.content(id: "22222222-2222-2222-2222-222222222222", owner: "alice", slug: "alice-slug", tabcoins: 2)]
        let result = TabCoinVoteResult(tabcoins: 99, tabcoinsCredit: 99, tabcoinsDebit: 0)
        ContentReducer.reduce(&state, .voteResult(username: "nobody", slug: "nope", result))
        #expect(state.voteInFlight == false) // still cleared
        #expect(state.children[0].tabcoins == 2) // unchanged
    }

    @Test("composeDone prepends the new content into children and transitions to loaded")
    func composeDonePrepends() {
        var state = ContentState()
        state.phase = .submitting
        state.children = [Self.content(id: "22222222-2222-2222-2222-222222222222", slug: "old")]
        let reply = Self.content(id: "33333333-3333-3333-3333-333333333333", slug: "new")
        ContentReducer.reduce(&state, .composeDone(reply))
        #expect(state.phase == .loaded)
        #expect(state.children.count == 2)
        #expect(state.children.first?.slug == "new") // prepended
        #expect(state.error == nil)
    }

    @Test("failed with no root drops to .failed")
    func failedNoRootDropsToFailed() {
        var state = ContentState()
        state.phase = .loading
        ContentReducer.reduce(&state, .failed(Self.error("boom")))
        #expect(state.phase == .failed)
        #expect(state.error?.message == "boom")
    }

    @Test("failed with an existing root keeps it visible and records the error")
    func failedKeepsRoot() {
        var state = ContentState()
        state.phase = .submitting
        state.root = Self.content(id: "11111111-1111-1111-1111-111111111111")
        ContentReducer.reduce(&state, .failed(Self.error("vote failed")))
        #expect(state.phase == .loaded) // root stays visible
        #expect(state.root != nil)
        #expect(state.error?.message == "vote failed")
    }

    @Test("clearError clears the error")
    func clearError() {
        var state = ContentState()
        state.error = Self.error("old")
        ContentReducer.reduce(&state, .clearError)
        #expect(state.error == nil)
    }
}