import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SettingsModel {
    public var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }
    public var tint: String {
        didSet { defaults.set(tint, forKey: Key.tint) }
    }
    public var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Key.language)
            if language == .system {
                defaults.removeObject(forKey: Key.systemLanguages)
            } else {
                defaults.set([language.rawValue], forKey: Key.systemLanguages)
            }
            languageSetting.language = language
        }
    }
    public let appIcon = AppIcon.standard
    public var isConfirmingTasteReset = false
    public let info: AppInfo
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let languageSetting: LanguageSetting

    public init(
        defaults: UserDefaults = .standard, info: AppInfo = .main,
        languageSetting: LanguageSetting = .shared
    ) {
        self.defaults = defaults
        self.info = info
        self.languageSetting = languageSetting
        let language =
            defaults.string(forKey: Key.language).flatMap(AppLanguage.init(rawValue:)) ?? .system
        languageSetting.language = language
        self.language = language
        appearance =
            defaults.string(forKey: Key.appearance).flatMap(Appearance.init(rawValue:)) ?? .system
        tint = defaults.string(forKey: Key.tint) ?? RetroColor.default.hex
    }

    public var locale: Locale { languageSetting.locale }

    public var tasteResetTitle: String { String(appLocalized: "Reset Your Taste Profile?") }

    public var tasteResetMessage: String {
        String(
            appLocalized: "For You starts over from what you do from now on. Your Library stays.")
    }

    public func confirmTasteReset() {
        isConfirmingTasteReset = true
    }

    public func resetTaste(at date: Date = .now) {
        defaults.set(date, forKey: TasteProfile.resetKey)
        isConfirmingTasteReset = false
    }

    private enum Key {
        static let appearance = "tably.settings.appearance"
        static let language = "tably.settings.language"
        static let systemLanguages = "AppleLanguages"
        static let tint = "tably.settings.tint"
    }
}
