import Foundation
import TablyDomain

public enum FeedKind: String, CaseIterable, Identifiable, Sendable {
    case tabNews, sources

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .tabNews: "TabNews"
        case .sources: String(appLocalized: "Sources")
        }
    }

    public var symbol: String {
        switch self {
        case .tabNews: "newspaper"
        case .sources: "dot.radiowaves.up.forward"
        }
    }
}
