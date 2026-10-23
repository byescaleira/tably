import FeatureCore
import Foundation
import Synchronization
import TablyData
import TablyDomain
import Testing

@testable import FeatureHome

struct StubHighlights: PublicationRepository {
    let result: Result<[Publication], TablyError>
    let requests = RequestCount()

    static func post(_ id: String, hoursAgo: Double, now: Date, kind: Publication.Kind = .content)
        -> Publication
    {
        var publication = Publication(
            id: id, reference: PublicationReference(username: "filipe", slug: "post-\(id)"))
        publication.title = "Post \(id)"
        publication.kind = kind
        publication.publishedAt = now.addingTimeInterval(-hoursAgo * 3_600)
        return publication
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        requests.increment()
        #expect(query.order == .relevant)
        return Page(items: try result.get(), page: 1, nextPage: 2)
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        throw TablyError.onFetch
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        throw TablyError.onFetch
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        throw TablyError.onFetch
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        throw TablyError.onFetch
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.onFetch
    }

    func delete(_ reference: PublicationReference) async throws {
        throw TablyError.onFetch
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

final class RequestCount: Sendable {
    private let storage = Mutex(0)

    var value: Int { storage.withLock { $0 } }

    func increment() {
        storage.withLock { $0 += 1 }
    }
}

@MainActor
struct HomeModelTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func model(_ stub: StubHighlights) throws -> HomeModel {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = stub
        return HomeModel(repositories: repositories, now: { [now] in now })
    }

    @Test func highlightsAreTheTopPostsOfTheLastDay() async throws {
        let posts = [
            StubHighlights.post("old", hoursAgo: 30, now: now),
            StubHighlights.post("ad", hoursAgo: 1, now: now, kind: .ad),
            StubHighlights.post("a", hoursAgo: 2, now: now),
            StubHighlights.post("b", hoursAgo: 5, now: now),
            StubHighlights.post("c", hoursAgo: 23, now: now),
            StubHighlights.post("d", hoursAgo: 12, now: now),
        ]
        let home = try model(StubHighlights(result: .success(posts)))
        #expect(home.isLoading)
        #expect(home.highlights.count == HomeModel.highlightCount)
        await home.load()
        #expect(home.highlights.map(\.id) == ["a", "b", "c"])
    }

    @Test func withoutPostsFromTodayTheTopOfRelevantShows() async throws {
        let posts = ["x", "y", "z", "w"].map { StubHighlights.post($0, hoursAgo: 48, now: now) }
        let home = try model(StubHighlights(result: .success(posts)))
        await home.load()
        #expect(home.highlights.map(\.id) == ["x", "y", "z"])
    }

    @Test func aFailedLoadOffersAnotherTry() async throws {
        let home = try model(StubHighlights(result: .failure(.offline)))
        await home.load()
        #expect(home.failure == .offline)
        #expect(home.failureTitle == String(appLocalized: "No connection"))
        #expect(home.highlights.isEmpty)
    }

    @Test func comingBackSoonDoesNotReload() async throws {
        let stub = StubHighlights(
            result: .success([StubHighlights.post("a", hoursAgo: 1, now: now)]))
        let home = try model(stub)
        await home.start()
        await home.start()
        #expect(stub.requests.value == 1)
    }

    @Test func withoutAnAccountTheBalanceIsNotShown() async throws {
        let home = try model(StubHighlights(result: .success([])))
        #expect(!home.isSignedIn)
        #expect(home.person == nil)
        #expect(home.tabcoinsText == String(appLocalized: "\(0) tabcoins"))
    }

    @Test func theDashboardShowsTheWeekRatingsAndLikes() async throws {
        let store = MemoryLibraryStore()
        var person = Person(id: "1", username: "leitora")
        person.tabcoins = 20
        let today = BalanceTrend.day(of: now)
        for (index, value) in [10, 14, 20].enumerated() {
            await store.saveBalance(
                BalanceRecord(
                    owner: "1", day: today.addingTimeInterval(Double(index - 2) * 86_400),
                    tabcoins: value, tabcash: 0))
        }
        let post = StubHighlights.post("a", hoursAgo: 1, now: now)
        await store.saveVote(
            VoteRecord(publication: post, owner: "1", direction: .down, votedAt: now))
        await store.saveLike(LikeRecord(publication: post, likedAt: now))
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = StubHighlights(result: .success([]))
        let library = LibraryState(store: store)
        let home = HomeModel(
            repositories: repositories, library: library, samplePerson: person,
            now: { [now] in now }
        )
        await home.loadLibrary()
        #expect(home.weekChange == 10)
        #expect(home.weekChangeText == String(appLocalized: "+\("10") this week"))
        #expect(home.bars.map(\.tabcoins) == [10, 14, 20])
        #expect(home.shownVotes.count == 1)
        #expect(home.summary(of: home.shownVotes[0]).activity?.isEmpty == false)
        #expect(home.shownLikes.count == 1)
        home.showInLibrary(.rated)
        #expect(library.requestedScope == .rated)
    }

    @Test func forYouRanksTodaysFeedWhenProIsOn() async throws {
        let store = MemoryLibraryStore()
        for index in 0..<5 {
            await store.saveLike(
                LikeRecord(
                    publication: StubHighlights.post("l\(index)", hoursAgo: 30, now: now),
                    likedAt: now))
        }
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = StubHighlights(
            result: .success(
                ["a", "b", "c", "new"].map { StubHighlights.post($0, hoursAgo: 1, now: now) }))
        let defaults = try #require(UserDefaults(suiteName: "home-\(UUID().uuidString)"))
        let off = HomeModel(
            repositories: repositories, library: LibraryState(store: store), defaults: defaults,
            now: { [now] in now }
        )
        await off.load()
        await off.loadLibrary()
        #expect(off.suggestions.isEmpty)
        let on = HomeModel(
            repositories: repositories, library: LibraryState(store: store),
            isProOn: { true }, defaults: defaults, now: { [now] in now }
        )
        await on.load()
        await on.loadLibrary()
        #expect(on.suggestions.map(\.publication.id) == ["new"])
        #expect(
            on.summary(of: on.suggestions[0]).activity == String(appLocalized: "An author you like")
        )
        defaults.set(now, forKey: TasteProfile.resetKey)
        await on.loadLibrary()
        #expect(on.suggestions.isEmpty)
    }

    @Test func comingBackAfterTenMinutesReloadsTheAccount() async throws {
        let clock = Clock(now)
        let account = CountingAccount()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = StubHighlights(result: .success([]))
        repositories.account = account
        let session = SessionModel(repositories: repositories)
        await session.apply(.signedIn)
        let home = HomeModel(
            repositories: repositories, session: session, now: { clock.now })
        await home.start()
        let opened = account.loads
        clock.advance(by: HomeModel.staleInterval - 1)
        await home.start()
        #expect(account.loads == opened)
        clock.advance(by: 2)
        await home.start()
        #expect(account.loads == opened + 1)
    }
}

final class Clock: Sendable {
    private let storage: Mutex<Date>

    init(_ date: Date) {
        storage = Mutex(date)
    }

    var now: Date { storage.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        storage.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

final class CountingAccount: AccountRepository {
    private let count = Mutex(0)

    var loads: Int { count.withLock { $0 } }

    func sessionStates() async -> AsyncStream<SessionState> {
        AsyncStream { $0.yield(.signedIn) }
    }

    func currentAccount() async throws -> Account? {
        count.withLock { $0 += 1 }
        return Account(person: Person(id: "1", username: "leitora"))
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
