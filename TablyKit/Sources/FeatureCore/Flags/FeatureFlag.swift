import TablyDomain

public enum FeatureFlag: String, CaseIterable, Identifiable, Sendable {
    case guides
    case translation
    case pro
    case voices

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .guides: String(appLocalized: "Guides")
        case .translation: String(appLocalized: "Translation")
        case .pro: String(appLocalized: "Tably Pro Preview")
        case .voices: String(appLocalized: "Voices")
        }
    }

    public var defaultValue: Bool {
        switch self {
        case .guides, .translation: true
        case .pro, .voices: false
        }
    }
}
