import SwiftUI
import TablyDesignSystem
import TablyDomain

public enum ProColor: String, CaseIterable, Identifiable, Sendable {
    case gold, midnight, forest, wine

    public var id: String { rawValue }

    public var hex: String {
        switch self {
        case .gold: "A07A1E"
        case .midnight: "2B4170"
        case .forest: "2D6A4F"
        case .wine: "7B2D43"
        }
    }

    public var color: Color {
        switch self {
        case .gold: .proGold
        case .midnight: .proMidnight
        case .forest: .proForest
        case .wine: .proWine
        }
    }

    public var name: String {
        switch self {
        case .gold: String(appLocalized: "Gold")
        case .midnight: String(appLocalized: "Midnight")
        case .forest: String(appLocalized: "Forest")
        case .wine: String(appLocalized: "Wine")
        }
    }

    public init?(hex: String) {
        let digits = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted).uppercased()
        guard let match = Self.allCases.first(where: { digits.hasPrefix($0.hex) }) else {
            return nil
        }
        self = match
    }
}

public enum ReadingTheme: String, CaseIterable, Identifiable, Sendable {
    case standard, sepia, paper, night

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .standard: String(appLocalized: "Standard")
        case .sepia: String(appLocalized: "Sepia")
        case .paper: String(appLocalized: "Paper")
        case .night: String(appLocalized: "Night")
        }
    }

    public var isPro: Bool { self != .standard }

    public var background: Color? {
        switch self {
        case .standard: nil
        case .sepia: .readingSepiaBackground
        case .paper: .readingPaperBackground
        case .night: .readingNightBackground
        }
    }

    public var text: Color? {
        switch self {
        case .standard: nil
        case .sepia: .readingSepiaText
        case .paper: .readingPaperText
        case .night: .readingNightText
        }
    }

    public var secondary: Color? {
        switch self {
        case .standard: nil
        case .sepia: .readingSepiaSecondary
        case .paper: .readingPaperSecondary
        case .night: .readingNightSecondary
        }
    }

    public var scheme: ColorScheme? {
        switch self {
        case .standard: nil
        case .sepia, .paper: .light
        case .night: .dark
        }
    }
}

extension EnvironmentValues {
    @Entry public var readingTheme = ReadingTheme.standard
}

extension View {
    public func readingSurface() -> some View {
        modifier(ReadingSurface())
    }
}

private struct ReadingSurface: ViewModifier {
    @Environment(\.readingTheme) private var theme

    func body(content: Content) -> some View {
        if let background = theme.background, let text = theme.text,
            let secondary = theme.secondary, let scheme = theme.scheme
        {
            content
                .foregroundStyle(text, secondary)
                .background(background)
                .environment(\.colorScheme, scheme)
        } else {
            content.background(.groupedBackground)
        }
    }
}
