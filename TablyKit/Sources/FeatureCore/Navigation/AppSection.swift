import SwiftUI
import TablyDomain

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case home, feed, library, account

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: String(appLocalized: "Home")
        case .feed: String(appLocalized: "Feed")
        case .library: String(appLocalized: "Library")
        case .account: String(appLocalized: "You")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .feed: "newspaper"
        case .library: "books.vertical"
        case .account: "person.crop.circle"
        }
    }

    public var role: TabRole? {
        switch self {
        case .home, .feed, .library: nil
        case .account: .prominent
        }
    }

    public static var tabs: [AppSection] { allCases }
}
