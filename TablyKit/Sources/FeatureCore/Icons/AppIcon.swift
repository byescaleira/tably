import Foundation
import TablyDomain

public enum AppIcon: String, CaseIterable, Identifiable, Sendable {
    case standard, midnight, forest, wine, gold

    public var id: String { rawValue }

    public init(assetName: String?) {
        self = Self.allCases.first { $0.assetName == assetName } ?? .standard
    }

    public var assetName: String? {
        switch self {
        case .standard: nil
        case .midnight: "TablyIconMidnight"
        case .forest: "TablyIconForest"
        case .wine: "TablyIconWine"
        case .gold: "TablyIconGold"
        }
    }

    public var previewName: String { assetName ?? "TablyIcon" }

    public var isPro: Bool { self != .standard }

    public var title: String {
        switch self {
        case .standard: String(appLocalized: "Classic")
        case .midnight: String(appLocalized: "Midnight")
        case .forest: String(appLocalized: "Forest")
        case .wine: String(appLocalized: "Wine")
        case .gold: String(appLocalized: "Gold")
        }
    }
}
