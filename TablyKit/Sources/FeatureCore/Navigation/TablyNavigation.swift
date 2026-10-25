import Observation
import SwiftUI
import TablyDesignSystem

@MainActor @Observable
public final class TablyNavigation {
    public var selectedSection: AppSection = .home
    public var paths: [AppSection: [Route]] = [:]
    public private(set) var reading: [AppSection: Reading] = [:]
    public var readingPaths: [AppSection: [Route]] = [:]
    public private(set) var readsBeside = false
    @ObservationIgnored private var width: CGFloat = 0
    @ObservationIgnored private var isAccessibilitySize = false
    public private(set) var refreshes: [AppSection: Int] = [:]
    public var feedKind: FeedKind {
        didSet { defaults.set(feedKind.rawValue, forKey: Self.feedKindKey) }
    }
    @ObservationIgnored private let defaults: UserDefaults
    public var guide: Guide?
    public var isShowingPaywall = false
    public var isManagingSubscription = false
    public var sheet: Sheet?
    public private(set) var routeAfterSignIn: Route?
    public let terms: ParticipationTerms

    public init(
        terms: ParticipationTerms = ParticipationTerms(), defaults: UserDefaults = .standard
    ) {
        self.terms = terms
        self.defaults = defaults
        feedKind =
            defaults.string(forKey: Self.feedKindKey).flatMap(FeedKind.init(rawValue:)) ?? .tabNews
    }

    static let feedKindKey = "tably.feed.kind"

    public func presentPro(isOnHold: Bool) {
        if isOnHold { isManagingSubscription = true } else { isShowingPaywall = true }
    }

    public func showSources() {
        feedKind = .sources
        selectedSection = .feed
    }

    public struct Sheet: Identifiable, Equatable {
        public let id = UUID()
        public let route: Route
    }

    public func present(_ route: Route) {
        if case .compose = route, !terms.isAccepted {
            terms.perform { [weak self] in self?.sheet = Sheet(route: route) }
            return
        }
        sheet = Sheet(route: route)
    }

    public func dismissSheet() {
        sheet = nil
    }

    public func present(_ route: Route, isSignedIn: Bool) {
        if case .compose = route, !terms.isAccepted {
            terms.perform { [weak self] in self?.present(route, isSignedIn: isSignedIn) }
            return
        }
        guard isSignedIn else {
            routeAfterSignIn = route
            present(.signIn)
            return
        }
        routeAfterSignIn = nil
        present(route)
    }

    public func sheetClosed(isSignedIn: Bool) {
        guard let route = routeAfterSignIn else { return }
        routeAfterSignIn = nil
        if isSignedIn { present(route, isSignedIn: true) }
    }

    public struct Reading: Identifiable, Equatable {
        public let id = UUID()
        public let route: Route
    }

    public func path(for section: AppSection) -> Binding<[Route]> {
        Binding(get: { self.paths[section, default: []] }, set: { self.paths[section] = $0 })
    }

    public func readingPath(for section: AppSection) -> Binding<[Route]> {
        Binding(
            get: { self.readingPaths[section, default: []] },
            set: { self.readingPaths[section] = $0 })
    }

    public func splitsReading(_ section: AppSection) -> Bool {
        readsBeside && section.readsBeside
    }

    public func fit(width: CGFloat) {
        self.width = width
        refit()
    }

    public func fit(isAccessibilitySize: Bool) {
        self.isAccessibilitySize = isAccessibilitySize
        refit()
    }

    private func refit() {
        let wide =
            Self.opensRoutesBeside && !isAccessibilitySize
            && width >= .readableColumn + .inspectorIdeal
        guard wide != readsBeside else { return }
        readsBeside = wide
        if wide { moveStacksToReading() } else { moveReadingToStacks() }
    }

    public func open(_ route: Route, in section: AppSection) {
        open(route, in: section, fromReading: false)
    }

    public func open(_ route: Route, in section: AppSection, fromReading: Bool) {
        selectedSection = section
        guard splitsReading(section) else {
            paths[section, default: []].append(route)
            return
        }
        if fromReading, reading[section] != nil {
            readingPaths[section, default: []].append(route)
        } else {
            reading[section] = Reading(route: route)
            readingPaths[section] = []
        }
    }

    public func openDrafts() {
        let section = selectedSection
        let top =
            reading[section].map { readingPaths[section]?.last ?? $0.route }
            ?? paths[section]?.last
        guard top != .drafts else { return }
        open(.drafts, in: section)
    }

    public func close(in section: AppSection, reading isReading: Bool) {
        if isReading {
            if readingPaths[section]?.isEmpty == false {
                readingPaths[section]?.removeLast()
            } else {
                closeReading(in: section)
            }
        } else if paths[section]?.isEmpty == false {
            paths[section]?.removeLast()
        }
    }

    public func closeReading(in section: AppSection) {
        reading[section] = nil
        readingPaths[section] = []
    }

    public var canRefresh: Bool { selectedSection.refreshes }

    public func refreshSelected() {
        guard canRefresh else { return }
        refreshes[selectedSection, default: 0] += 1
    }

    public func refreshCount(for section: AppSection) -> Int {
        refreshes[section, default: 0]
    }

    public func selectTab(at index: Int) {
        let tabs = AppSection.tabs
        guard tabs.indices.contains(index) else { return }
        selectedSection = tabs[index]
    }

    public func reset() {
        paths = [:]
        reading = [:]
        readingPaths = [:]
    }

    private func moveStacksToReading() {
        for section in AppSection.allCases where section.readsBeside {
            guard let first = paths[section]?.first else { continue }
            reading[section] = Reading(route: first)
            readingPaths[section] = Array(paths[section, default: []].dropFirst())
            paths[section] = []
        }
    }

    private func moveReadingToStacks() {
        for (section, opened) in reading {
            paths[section, default: []] += [opened.route] + readingPaths[section, default: []]
        }
        reading = [:]
        readingPaths = [:]
    }

    static var opensRoutesBeside: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }
}
