import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct NavigationTests {
    @Test func aRouteThatNeedsAnAccountWaitsForSignIn() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.present(.compose(.newPost), isSignedIn: false)
        #expect(navigation.sheet?.route == .signIn)
        navigation.dismissSheet()
        navigation.sheetClosed(isSignedIn: true)
        #expect(navigation.sheet?.route == .compose(.newPost))
        navigation.dismissSheet()
        navigation.present(.compose(.newPost), isSignedIn: false)
        navigation.dismissSheet()
        navigation.sheetClosed(isSignedIn: false)
        #expect(navigation.sheet == nil)
        #expect(navigation.routeAfterSignIn == nil)
        navigation.present(.compose(.newPost), isSignedIn: true)
        #expect(navigation.sheet?.route == .compose(.newPost))
    }

    private static let post = Route.publication(PublicationReference(username: "a", slug: "b"))
    private static let other = Route.publication(PublicationReference(username: "c", slug: "d"))

    @Test func pushesInCompactWidth() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 800))
        navigation.open(.person(username: "filipe"), in: .feed)
        #expect(navigation.paths[.feed] == [.person(username: "filipe")])
        #expect(navigation.reading[.feed] == nil)
        navigation.close(in: .feed, reading: false)
        #expect(navigation.paths[.feed]?.isEmpty == true)
    }

    @Test func listsReadInTheWideColumnAndOpeningAgainSwapsThePost() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        #expect(navigation.splitsReading(.feed) == Self.readsBesideHere)
        guard Self.readsBesideHere else { return }
        navigation.open(Self.post, in: .feed)
        let first = navigation.reading[.feed]
        #expect(first?.route == Self.post)
        navigation.open(.person(username: "a"), in: .feed, fromReading: true)
        #expect(navigation.readingPaths[.feed] == [.person(username: "a")])
        navigation.open(Self.other, in: .feed)
        #expect(navigation.reading[.feed]?.route == Self.other)
        #expect(navigation.reading[.feed]?.id != first?.id)
        #expect(navigation.readingPaths[.feed]?.isEmpty == true)
        #expect(navigation.paths[.feed, default: []].isEmpty)
    }

    @Test func draftsOpenOnceInTheCurrentTab() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 800))
        navigation.selectedSection = .feed
        navigation.openDrafts()
        navigation.openDrafts()
        #expect(navigation.paths[.feed] == [.drafts])
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        navigation.selectedSection = .library
        navigation.openDrafts()
        navigation.openDrafts()
        #expect(navigation.reading[.library]?.route == .drafts)
        #expect(navigation.readingPaths[.library, default: []].isEmpty)
    }

    @Test func closingTheReadingColumnStepsBackThenEmpties() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        navigation.open(Self.post, in: .library)
        navigation.open(.person(username: "a"), in: .library, fromReading: true)
        navigation.close(in: .library, reading: true)
        #expect(navigation.readingPaths[.library]?.isEmpty == true)
        #expect(navigation.reading[.library] != nil)
        navigation.close(in: .library, reading: true)
        #expect(navigation.reading[.library] == nil)
    }

    @Test func wideningTheWindowMovesTheStackIntoTheReading() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 800))
        navigation.open(Self.post, in: .feed)
        navigation.open(.person(username: "a"), in: .feed)
        navigation.open(Self.other, in: .home)
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        #expect(navigation.reading[.feed]?.route == Self.post)
        #expect(navigation.readingPaths[.feed] == [.person(username: "a")])
        #expect(navigation.paths[.feed, default: []].isEmpty)
        #expect(navigation.paths[.home] == [Self.other])
    }

    @Test func accessibilitySizesKeepOneColumn() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        navigation.open(Self.post, in: .feed)
        navigation.fit(.flat(width: 1200, isAccessibilitySize: true))
        #expect(!navigation.splitsReading(.feed))
        #expect(navigation.paths[.feed] == [Self.post])
        navigation.fit(.flat(width: 1200))
        #expect(navigation.splitsReading(.feed))
    }

    @Test func dashboardsPushEvenWhenWide() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        navigation.open(Self.post, in: .home)
        #expect(navigation.paths[.home] == [Self.post])
        #expect(navigation.reading[.home] == nil)
    }

    @Test func narrowingTheWindowMovesTheReadingIntoTheStack() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        navigation.open(Self.post, in: .feed)
        navigation.open(.person(username: "a"), in: .feed, fromReading: true)
        navigation.selectedSection = .home
        #expect(navigation.reading[.feed] != nil)
        navigation.fit(.flat(width: 700))
        #expect(navigation.reading.isEmpty)
        #expect(navigation.paths[.feed] == [Self.post, .person(username: "a")])
    }

    @Test func anArticleFromASourceReadsBesideTheList() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        let article = SourceArticle(
            id: "1", sourceID: "blog.example.com/feed", sourceTitle: "Blog", title: "Hello")
        navigation.open(.article(article), in: .feed)
        #expect(navigation.reading[.feed]?.route == .article(article))
        #expect(navigation.paths[.feed, default: []].isEmpty)
    }

    @Test func theFeedRemembersTabNewsOrSourcesAndHomeOpensSources() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let navigation = TablyNavigation(terms: Self.acceptedTerms(), defaults: defaults)
        #expect(navigation.feedKind == .tabNews)
        navigation.showSources()
        #expect(navigation.selectedSection == .feed)
        #expect(
            TablyNavigation(terms: Self.acceptedTerms(), defaults: defaults).feedKind == .sources)
    }

    @Test func refreshGoesOnlyToTabsThatLoadFromTabNews() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.selectedSection = .library
        navigation.refreshSelected()
        #expect(navigation.refreshes.isEmpty)
        navigation.selectedSection = .feed
        navigation.refreshSelected()
        navigation.refreshSelected()
        #expect(navigation.refreshCount(for: .feed) == 2)
        #expect(navigation.refreshCount(for: .home) == 0)
    }

    @Test func numberedShortcutsPickTheTabsInOrder() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.selectTab(at: 1)
        #expect(navigation.selectedSection == AppSection.tabs[1])
        navigation.selectTab(at: 99)
        #expect(navigation.selectedSection == AppSection.tabs[1])
    }

    private static var readsBesideHere: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }

    static func acceptedTerms() -> ParticipationTerms {
        let terms = ParticipationTerms(
            defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
        terms.accept()
        return terms
    }

    @Test func composingAsksForTheTermsOnce() {
        let terms = ParticipationTerms(
            defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
        let navigation = TablyNavigation(terms: terms)
        navigation.present(.compose(.newPost), isSignedIn: true)
        #expect(navigation.sheet == nil)
        #expect(terms.isAsking)
        terms.accept()
        terms.finish()
        #expect(navigation.sheet?.route == .compose(.newPost))
        navigation.dismissSheet()
        navigation.present(.compose(.newPost))
        #expect(navigation.sheet?.route == .compose(.newPost))
        #expect(!terms.isAsking)
    }

    @Test func theTermsComeBeforeSigningIn() {
        let terms = ParticipationTerms(
            defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
        let navigation = TablyNavigation(terms: terms)
        navigation.present(.compose(.newPost), isSignedIn: false)
        #expect(navigation.sheet == nil)
        #expect(terms.isAsking)
        terms.accept()
        terms.finish()
        #expect(navigation.sheet?.route == .signIn)
    }
}
