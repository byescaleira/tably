import FeatureCore
import Foundation
import Testing

@testable import FeatureSettings

@MainActor
struct ProStyleTests {
    private func settings() throws -> SettingsModel {
        SettingsModel(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
    }

    @Test func proColorsAndReadingThemesFallBackWithoutPro() throws {
        let settings = try settings()
        settings.tint = ProColor.midnight.hex
        settings.readingTheme = .sepia
        #expect(settings.effectiveTint == ProColor.midnight.hex)
        #expect(settings.effectiveReadingTheme == .sepia)
        settings.isProActive = false
        #expect(settings.effectiveTint == RetroColor.default.hex)
        #expect(settings.effectiveReadingTheme == .standard)
        #expect(settings.readingTheme == .sepia)
        settings.isProActive = true
        #expect(settings.effectiveReadingTheme == .sepia)
    }

    @Test func freeColorsAndTheStandardThemeNeverChange() throws {
        let settings = try settings()
        settings.tint = RetroColor.teal.hex
        settings.isProActive = false
        #expect(settings.effectiveTint == RetroColor.teal.hex)
        #expect(settings.effectiveReadingTheme == .standard)
    }

    @Test func onlyTheClassicIconIsFree() {
        #expect(AppIcon.allCases.filter { !$0.isPro } == [.standard])
        #expect(AppIcon(assetName: "TablyIconForest") == .forest)
        #expect(AppIcon(assetName: nil) == .standard)
        #expect(ReadingTheme.allCases.filter { !$0.isPro } == [.standard])
    }
}
