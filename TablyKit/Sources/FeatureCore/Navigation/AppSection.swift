import SwiftUI
import TablyDomain

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case home, feed, library, settings, search

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: String(appLocalized: "Home")
        case .feed: String(appLocalized: "Feed")
        case .library: String(appLocalized: "Library")
        case .settings: String(appLocalized: "Settings")
        case .search: String(appLocalized: "Search")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .feed: "newspaper"
        case .library: "books.vertical"
        case .settings: "gearshape"
        case .search: "magnifyingglass"
        }
    }

    public var readsBeside: Bool {
        switch self {
        case .feed, .library: true
        case .home, .settings, .search: false
        }
    }

    public var refreshes: Bool {
        switch self {
        case .home, .feed: true
        case .library, .settings, .search: false
        }
    }

    public var role: TabRole? {
        switch self {
        case .home, .feed, .library, .settings: nil
        case .search:
            if #available(iOS 27, macOS 27, tvOS 27, visionOS 27, *) { .prominent } else { .search }
        }
    }

    public static var tabs: [AppSection] { allCases }
}
