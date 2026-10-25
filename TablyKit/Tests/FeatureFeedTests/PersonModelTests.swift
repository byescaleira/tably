import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureFeed

@MainActor
struct PersonModelTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)

    private var filipe: Person {
        var person = Person(id: "u1", username: "filipe", bio: "Criador do **TabNews**")
        person.tabcoins = 120
        person.tabcash = 45
        person.createdAt = date.addingTimeInterval(-400 * 86_400)
        return person
    }

    private func model(_ stub: StubFeed) throws -> PersonModel {
        PersonModel(username: "filipe", repositories: try stub.repositories()) { [date] in date }
    }

    @Test func loadsTheProfileAndThePosts() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(
            StubFeed.page(["a", "b"], next: 2))
        let person = try model(stub)
        await person.load()
        await person.loadPublications()
        #expect(person.phase == .loaded)
        #expect(person.hasBio)
        #expect(person.tabcoinsText == String(appLocalized: "\(120) tabcoins"))
        #expect(person.tabcashText == String(appLocalized: "\(45) tabcash"))
        #expect(person.memberSinceText?.isEmpty == false)
        #expect(person.authorSymbol == "f.circle.fill")
        #expect(PersonModel.symbol(of: .comments) == "bubble.left")
        #expect(person.showsHero)
        #expect(person.accessibilityHeader.contains(String(appLocalized: "\(120) tabcoins")))
        #expect(!person.accessibilityHeader.contains(" · "))
        #expect(person.publications.map(\.id) == ["a", "b"])
        #expect(!person.showsEmptyList)
    }

    @Test func switchingToCommentsReloadsTheList() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(StubFeed.page(["a"]))
        stub.contentPages[.init(scope: .comments, page: 1)] = .success(StubFeed.page([]))
        let person = try model(stub)
        await person.load()
        await person.loadPublications()
        person.scope = .comments
        #expect(person.publications.isEmpty)
        #expect(person.listPhase == .loading)
        #expect(person.loadingListLabel == String(appLocalized: "Loading comments"))
        await person.loadPublications()
        #expect(person.showsEmptyList)
        #expect(person.emptyListText == String(appLocalized: "No comments yet"))
        #expect(person.emptyListAnimation == .conversation)
    }

    @Test func pagesWithoutRepeats() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(
            StubFeed.page(["a", "b"], next: 2))
        stub.contentPages[.init(scope: .posts, page: 2)] = .success(
            StubFeed.page(["b", "c"], 2))
        let person = try model(stub)
        await person.load()
        await person.loadPublications()
        await person.loadMoreIfNeeded(after: person.publications[1])
        #expect(person.publications.map(\.id) == ["a", "b", "c"])
        #expect(person.nextPage == nil)
    }

    @Test func anUnknownUserIsNotFound() async throws {
        let person = try model(StubFeed())
        await person.load()
        await person.loadPublications()
        #expect(person.isUnavailable)
        #expect(person.showsEmptyState)
        #expect(person.emptyStateAction == .back)
        #expect(person.emptyStateActionTitle == String(appLocalized: "Back"))
        #expect(person.listPhase == .loading)
    }

    @Test func aFailedProfileOffersRetry() async throws {
        var stub = StubFeed()
        stub.person = .failure(.offline)
        let person = try model(stub)
        #expect(person.accessibilityHeader == String(appLocalized: "Loading profile"))
        await person.load()
        #expect(person.failure == .offline)
        #expect(person.emptyStateAction == .retry)
        #expect(person.emptyStateActionTitle == String(appLocalized: "Try Again"))
    }

    @Test func aFailedListKeepsTheProfile() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .failure(.serverUnavailable)
        let person = try model(stub)
        await person.load()
        await person.loadPublications()
        #expect(!person.showsEmptyState)
        #expect(person.listFailure == .serverUnavailable)
        #expect(!person.listFailureDescription.isEmpty)
    }

    @Test func switchingScopeWhileAPageLoadsLetsPagingContinue() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(
            StubFeed.page(["a"], next: 2))
        stub.contentPages[.init(scope: .posts, page: 2)] = .success(StubFeed.page(["b"], 2))
        stub.contentPages[.init(scope: .comments, page: 1)] = .success(StubFeed.page(["c"]))
        stub.gatedPage = 2
        let person = try model(stub)
        await person.start()
        let paging = Task { await person.loadMore() }
        await stub.gate.untilWaiting()
        #expect(person.isLoadingMore)
        person.scope = .comments
        #expect(!person.isLoadingMore)
        await person.start()
        stub.gate.open()
        await paging.value
        #expect(!person.isLoadingMore)
        #expect(person.publications.map(\.id) == ["c"])
        person.scope = .posts
        await person.start()
        await person.loadMore()
        #expect(person.publications.map(\.id) == ["a", "b"])
    }

    @Test func comingBackKeepsTheListAndAFailedRefreshKeepsTheProfile() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(StubFeed.page(["a"]))
        let person = try model(stub)
        await person.start()
        await person.start()
        #expect(stub.contentRequests.value == 1)
        stub.outage.turnOn()
        await person.reload()
        #expect(person.phase == .loaded)
        #expect(person.person != nil)
        #expect(!person.showsEmptyState)
        #expect(person.publications.map(\.id) == ["a"])
        #expect(person.refreshError == .serverUnavailable)
        #expect(!person.footerErrorDescription.isEmpty)
    }

    @Test func switchingScopeAfterAFailedRefreshPagesAgain() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        stub.contentPages[.init(scope: .posts, page: 1)] = .success(StubFeed.page(["a"]))
        stub.contentPages[.init(scope: .comments, page: 1)] = .success(
            StubFeed.page(["c"], next: 2))
        stub.contentPages[.init(scope: .comments, page: 2)] = .success(StubFeed.page(["d"], 2))
        let person = try model(stub)
        await person.start()
        stub.outage.turnOn()
        await person.reload()
        #expect(person.footerError == .serverUnavailable)
        stub.outage.turnOff()
        person.scope = .comments
        #expect(person.footerError == nil)
        await person.start()
        await person.loadMoreIfNeeded(after: person.publications[0])
        #expect(person.footerError == nil)
        #expect(person.publications.map(\.id) == ["c", "d"])
    }

    @Test func reloadingRetriesAFailedProfile() async throws {
        var stub = StubFeed()
        stub.person = .failure(.offline)
        let person = try model(stub)
        await person.start()
        #expect(person.emptyStateAction == .retry)
        await person.reload()
        #expect(person.failure == .offline)
    }

    @Test func commentsInTheListUseTheirText() async throws {
        var stub = StubFeed()
        stub.person = .success(filipe)
        var comment = StubFeed.publication("c", title: nil)
        comment.title = nil
        comment.parentID = "root"
        comment.body = "Ótima **ideia**!"
        stub.contentPages[.init(scope: .comments, page: 1)] = .success(
            Page(items: [comment], page: 1))
        let person = try model(stub)
        person.scope = .comments
        await person.start()
        #expect(person.publications.first?.title == "Ótima ideia!")
    }

    @Test func theHeroOnlyShowsWhatTheAPIBrings() async throws {
        var stub = StubFeed()
        stub.person = .success(Person(id: "u2", username: "nova"))
        let person = try model(stub)
        #expect(person.memberSinceText != nil)
        #expect(person.tabcoinsText != nil)
        await person.load()
        #expect(person.memberSinceText == nil)
        #expect(person.tabcoinsText == nil)
        #expect(person.tabcashText == nil)
        #expect(!person.showsHero)
        #expect(person.accessibilityHeader.isEmpty)
    }

    @Test func aBlockedPersonCanBeUnblockedFromTheProfile() async throws {
        let library = LibraryState(store: MemoryLibraryStore())
        let person = PersonModel(
            username: "filipe", repositories: try StubFeed().repositories(), library: library)
        #expect(person.canBlock)
        person.block()
        await library.blockConfirmed()
        #expect(person.isBlocked)
        #expect(person.blockedListText.contains("@filipe"))
        await person.unblock()
        #expect(!person.isBlocked)
        let own = PersonModel(
            username: "filipe", repositories: try StubFeed().repositories(), library: library,
            isOwnProfile: true)
        #expect(!own.canBlock)
    }
}
