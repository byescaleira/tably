import Testing

@testable import FeatureCore

@MainActor
struct NavigationTests {
    @Test func pushesInCompactWidth() {
        let navigation = TablyNavigation()
        navigation.open(.person(username: "filipe"), in: .home, beside: false)
        #expect(navigation.paths[.home] == [.person(username: "filipe")])
        navigation.close(in: .home, inspecting: false)
        #expect(navigation.paths[.home]?.isEmpty == true)
    }

    @Test func opensBesideInRegularWidthAndStacksInside() {
        let navigation = TablyNavigation()
        navigation.open(.person(username: "a"), in: .home, beside: true)
        #expect(navigation.inspector?.route == .person(username: "a"))
        navigation.open(.person(username: "b"), in: .home, beside: true)
        #expect(navigation.inspectorPath == [.person(username: "b")])
        navigation.close(in: .home, inspecting: true)
        navigation.close(in: .home, inspecting: true)
        #expect(navigation.inspector == nil)
    }

    @Test func switchingTabsClosesTheInspectorOfAnotherTab() {
        let navigation = TablyNavigation()
        navigation.open(.person(username: "a"), in: .home, beside: true)
        navigation.selectedSection = .settings
        navigation.closeInspectorOutsideSelection()
        #expect(navigation.inspector == nil)
    }
}
