import TablyDomain

public enum FeatureFlag: String, CaseIterable, Identifiable, Sendable {
    case guides
    case translation

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .guides: String(appLocalized: "Guides")
        case .translation: String(appLocalized: "Translation")
        }
    }

    public var defaultValue: Bool {
        switch self {
        case .guides, .translation: true
        }
    }
}
