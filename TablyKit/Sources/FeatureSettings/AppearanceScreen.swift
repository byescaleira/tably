import FeatureCore
import SwiftUI
import TablyDesignSystem

struct AppearanceScreen: View {
    var body: some View {
        SettingsPage("Appearance") {
            ThemeSection()
            AccentColorSection()
            ProColorSection()
            ReadingThemeSection()
            AppIconSection()
            ProShowcaseSection(.appearance)
        }
    }
}
