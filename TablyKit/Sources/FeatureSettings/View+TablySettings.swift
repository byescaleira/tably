import FeatureCore
import SwiftUI
import TablyDesignSystem

extension View {
    public func tablySettings(_ settings: SettingsModel) -> some View {
        modifier(AppearanceModifier()).environment(settings)
    }
}

private struct AppearanceModifier: ViewModifier {
    @Environment(SettingsModel.self) private var settings

    func body(content: Content) -> some View {
        content
            .appTint(tint)
            .readsLiteMode()
            .environment(\.readingTheme, settings.effectiveReadingTheme)
            .environment(\.locale, settings.locale)
            .onChange(of: settings.appearance, initial: true) { settings.appearance.apply() }
            .onChange(of: settings.effectiveTint, initial: true) {
                Appearance.applyTint(tint)
            }
    }

    private var tint: Color {
        ProColor(hex: settings.effectiveTint)?.color ?? RetroColor(hex: settings.effectiveTint)?
            .color
            ?? Color(hex: settings.effectiveTint)
    }
}
