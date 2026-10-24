import SwiftUI
import TablyDomain

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case home, feed, publish, library, account

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: String(appLocalized: "Home")
        case .feed: String(appLocalized: "Feed")
        case .publish: String(appLocalized: "Publish")
        case .library: String(appLocalized: "Library")
        case .account: String(appLocalized: "You")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .feed: "newspaper"
        case .publish: "square.and.pencil"
        case .library: "books.vertical"
        case .account: "person.crop.circle"
        }
    }

    public var readsBeside: Bool {
        switch self {
        case .feed, .library: true
        case .home, .publish, .account: false
        }
    }

    public var refreshes: Bool {
        switch self {
        case .home, .feed: true
        case .publish, .library, .account: false
        }
    }

    public var role: TabRole? {
        switch self {
        case .home, .feed, .publish, .library: nil
        case .account: .prominent
        }
    }

    public static var tabs: [AppSection] {
        #if os(tvOS)
            allCases.filter { $0 != .publish }
        #else
            allCases
        #endif
    }
}
