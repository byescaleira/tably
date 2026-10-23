import SwiftUI
import TablyDomain

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case home, feed, account

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: String(appLocalized: "Home")
        case .feed: String(appLocalized: "Feed")
        case .account: String(appLocalized: "You")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .feed: "newspaper"
        case .account: "person.crop.circle"
        }
    }

    public var role: TabRole? {
        switch self {
        case .home, .feed: nil
        case .account: .prominent
        }
    }

    public static var tabs: [AppSection] { allCases }
}
