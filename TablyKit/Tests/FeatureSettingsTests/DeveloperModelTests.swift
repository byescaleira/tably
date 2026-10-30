import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureSettings

@MainActor
struct DeveloperModelTests {
    private func model() throws -> (DeveloperModel, UserDefaults) {
        let suite = "DeveloperModelTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let flags = FeatureFlags(
            defaults: defaults, overrides: FlagOverrides(prefix: "tably", suiteName: suite))
        let log = EventLog(subsystem: "DeveloperModelTests", capacity: 10)
        return (DeveloperModel(featureFlags: flags, log: log, defaults: defaults), defaults)
    }

    @Test func keepsTheRolloutGroupAndOtherAppsKeys() {
        let keys = DeveloperModel.preferenceKeys(
            in: [
                "tably.flags.installID", "tably.feed.order", "tably.settings.tint",
                "AppleLanguages",
            ])
        #expect(keys == ["tably.feed.order", "tably.settings.tint"])
    }

    @Test func deletesTheTablyPreferences() throws {
        let (model, defaults) = try model()
        defaults.set("recent", forKey: "tably.feed.order")
        defaults.set("install", forKey: "tably.flags.installID")
        model.isConfirmingDelete = true
        model.deletePreferences()
        #expect(defaults.string(forKey: "tably.feed.order") == nil)
        #expect(defaults.string(forKey: "tably.flags.installID") == "install")
        #expect(!model.isConfirmingDelete)
        #expect(model.deletedPreferences >= 1)
    }

    @Test func listsEveryFlagForTheDeveloperPage() throws {
        let (model, _) = try model()
        #expect(model.flags.states.map(\.key) == FeatureFlag.allCases.map(\.rawValue))
        model.flags.setChoice(.on, for: FeatureFlag.voices.rawValue)
        #expect(model.flags.changedCount == 1)
        model.flags.restoreDefaults()
        #expect(!model.flags.hasChanges)
    }
}
