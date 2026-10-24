import Foundation
import TablyDesignSystem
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

    @Test func pushesInCompactWidth() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.open(.person(username: "filipe"), in: .home, beside: false)
        #expect(navigation.paths[.home] == [.person(username: "filipe")])
        navigation.close(in: .home, inspecting: false)
        #expect(navigation.paths[.home]?.isEmpty == true)
    }

    @Test func opensBesideInRegularWidthAndStacksInside() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.open(.person(username: "a"), in: .home, beside: true)
        #expect(navigation.inspector?.route == .person(username: "a"))
        navigation.open(.person(username: "b"), in: .home, beside: true)
        #expect(navigation.inspectorPath == [.person(username: "b")])
        navigation.close(in: .home, inspecting: true)
        navigation.close(in: .home, inspecting: true)
        #expect(navigation.inspector == nil)
    }

    @Test func draftsOpenOnceInTheCurrentTab() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.selectedSection = .feed
        navigation.openDrafts()
        navigation.openDrafts()
        #expect(navigation.paths[.feed] == [.drafts])
        navigation.fit(width: .readableColumn + .inspectorIdeal)
        navigation.selectedSection = .home
        navigation.openDrafts()
        navigation.openDrafts()
        #expect(navigation.inspector?.route == .drafts)
        #expect(navigation.inspectorPath.isEmpty)
    }

    @Test func switchingTabsClosesTheInspectorOfAnotherTab() {
        let navigation = TablyNavigation(terms: Self.acceptedTerms())
        navigation.open(.person(username: "a"), in: .home, beside: true)
        navigation.selectedSection = .feed
        navigation.closeInspectorOutsideSelection()
        #expect(navigation.inspector == nil)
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
