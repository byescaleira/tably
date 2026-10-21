import SwiftUI
import TablyDomain

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case home, account, settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: String(appLocalized: "Home")
        case .account: String(appLocalized: "You")
        case .settings: String(appLocalized: "Settings")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .account: "person.crop.circle"
        case .settings: "gearshape"
        }
    }

    public var role: TabRole? {
        switch self {
        case .home, .account, .settings: nil
        }
    }

    public static var tabs: [AppSection] {
        #if os(tvOS)
            allCases.filter { $0 != .account }
        #else
            allCases
        #endif
    }
}
