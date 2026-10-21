import FeatureCore
import Foundation
import TablyDomain

struct ThemeSample {
    struct Row: Identifiable {
        let symbol: String
        let title: String
        let color: RetroColor
        let detail: String
        let fraction: Double

        var id: String { symbol }
    }

    let title: String
    let caption: String
    let headline: String
    let rows: [Row]
}

extension SettingsModel {
    var tintName: String { RetroColor.name(for: tint) }

    var themeFooter: String {
        switch appearance {
        case .system:
            String(appLocalized: "Tably follows the light and dark setting of your device.")
        case .light, .dark:
            String(appLocalized: "Tably keeps this look whatever your device uses.")
        }
    }

    var themeSample: ThemeSample {
        ThemeSample(
            title: String(appLocalized: "Home"),
            caption: String(appLocalized: "TabCoins today"),
            headline: 128.formatted(.number.locale(.app)),
            rows: [
                ThemeSample.Row(
                    symbol: "newspaper", title: String(appLocalized: "How I learned Swift"),
                    color: .mustard, detail: String(appLocalized: "Today"), fraction: 0.64),
                ThemeSample.Row(
                    symbol: "bubble.left.and.bubble.right",
                    title: String(appLocalized: "A native app for TabNews"), color: .teal,
                    detail: String(appLocalized: "Yesterday"), fraction: 0.3),
            ])
    }

    var languageFooter: String {
        String(
            appLocalized:
                "Tably changes language right away. System texts, such as the keyboard and date pickers, follow the next time the app opens."
        )
    }
}
