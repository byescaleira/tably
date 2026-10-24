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

    public var role: TabRole? {
        switch self {
        case .home, .feed, .library, .settings: nil
        case .search: .search
        }
    }

    public static var tabs: [AppSection] { allCases }
}
