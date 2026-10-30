import Foundation
import SwiftUI
import TablyDesignSystem
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct FoldNavigationTests {
    private static let post = Route.publication(PublicationReference(username: "a", slug: "b"))
    private static let other = Route.publication(PublicationReference(username: "c", slug: "d"))

    @Test func foldedSideBySideReadsBesideInEverySection() {
        let navigation = TablyNavigation(terms: NavigationTests.acceptedTerms())
        navigation.fit(.folded(.horizontal))
        guard Self.readsBesideHere else {
            #expect(navigation.layout == .stack)
            return
        }
        #expect(navigation.layout == .folded(.horizontal))
        #expect(!navigation.layout.readingComesFirst)
        #expect(AppSection.allCases.allSatisfy(navigation.splitsReading))
        navigation.open(Self.post, in: .home)
        #expect(navigation.reading[.home]?.route == Self.post)
        #expect(navigation.paths[.home, default: []].isEmpty)
    }

    @Test func foldedStackedPutsReadingFirst() {
        let navigation = TablyNavigation(terms: NavigationTests.acceptedTerms())
        navigation.fit(.folded(.vertical))
        guard Self.readsBesideHere else { return }
        #expect(navigation.layout == .folded(.vertical))
        #expect(navigation.layout.readingComesFirst)
        #expect(navigation.splitsReading(.settings))
    }

    @Test func foldingMovesStacksToReadingAndBack() {
        let navigation = TablyNavigation(terms: NavigationTests.acceptedTerms())
        navigation.fit(.flat(width: 669))
        navigation.open(Self.post, in: .home)
        navigation.open(.person(username: "a"), in: .home)
        navigation.open(.voices, in: .settings)
        navigation.fit(.folded(.horizontal))
        guard Self.readsBesideHere else { return }
        #expect(navigation.reading[.home]?.route == Self.post)
        #expect(navigation.readingPaths[.home] == [.person(username: "a")])
        #expect(navigation.reading[.settings]?.route == .voices)
        #expect(navigation.paths[.home, default: []].isEmpty)
        navigation.fit(.folded(.vertical))
        #expect(navigation.reading[.home]?.route == Self.post)
        navigation.fit(.flat(width: 669))
        #expect(navigation.reading.isEmpty)
        #expect(navigation.paths[.home] == [Self.post, .person(username: "a")])
        #expect(navigation.paths[.settings] == [.voices])
    }

    @Test func foldingFromColumnsKeepsTheFeedReading() {
        let navigation = TablyNavigation(terms: NavigationTests.acceptedTerms())
        navigation.fit(.flat(width: 1200))
        guard Self.readsBesideHere else { return }
        navigation.open(Self.post, in: .feed)
        navigation.open(Self.other, in: .home)
        let opened = navigation.reading[.feed]?.id
        navigation.fit(.folded(.horizontal))
        #expect(navigation.reading[.feed]?.id == opened)
        #expect(navigation.reading[.home]?.route == Self.other)
        navigation.fit(.flat(width: 1200))
        #expect(navigation.reading[.feed]?.id == opened)
        #expect(navigation.reading[.home] == nil)
        #expect(navigation.paths[.home] == [Self.other])
    }

    @Test func accessibilitySizeNeverFolds() {
        let navigation = TablyNavigation(terms: NavigationTests.acceptedTerms())
        navigation.fit(.folded(.horizontal, isAccessibilitySize: true))
        #expect(navigation.layout == .stack)
        #expect(!navigation.splitsReading(.feed))
    }

    private static var readsBesideHere: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }
}

extension LayoutContext {
    static func flat(width: CGFloat, isAccessibilitySize: Bool = false) -> LayoutContext {
        LayoutContext(
            size: CGSize(width: width, height: 800), isHorizontallyCompact: width < 700,
            isAccessibilitySize: isAccessibilitySize)
    }

    static func folded(_ axis: Axis, isAccessibilitySize: Bool = false) -> LayoutContext {
        let division =
            axis == .horizontal
            ? CGRect(x: 324.5, y: 0, width: 20, height: 951)
            : CGRect(x: 0, y: 324.5, width: 951, height: 20)
        let size =
            axis == .horizontal ? CGSize(width: 669, height: 951) : CGSize(width: 951, height: 669)
        return LayoutContext(
            size: size, isHorizontallyCompact: false, isAccessibilitySize: isAccessibilitySize,
            divisions: [division])
    }
}
