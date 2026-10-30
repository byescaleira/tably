#if DEBUG
    import FeatureCore
    import Foundation
    import TablyDomain
    import Testing

    @testable import FeatureSettings

    @MainActor
    struct DeveloperModelTests {
        private struct Fixture {
            let model: DeveloperModel
            let flags: FeatureFlags
            let defaults: UserDefaults
        }

        private func fixture() throws -> Fixture {
            let suite = "DeveloperModelTests.\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            let flags = FeatureFlags(
                defaults: defaults, overrides: FlagOverrides(prefix: "tably", suiteName: suite))
            let log = EventLog(subsystem: "DeveloperModelTests", capacity: 10)
            let model = DeveloperModel(
                featureFlags: flags, log: log, defaults: defaults, domain: suite)
            return Fixture(model: model, flags: flags, defaults: defaults)
        }

        @Test func keepsTheRolloutGroupAndOtherAppsKeys() {
            let keys = DeveloperModel.preferenceKeys(
                in: [
                    "tably.flags.installID", "tably.feed.order", "tably.settings.tint",
                    "AppleLanguages",
                ]
            )
            #expect(keys == ["tably.feed.order", "tably.settings.tint"])
        }

        @Test func deletesTheTablyPreferences() throws {
            let fixture = try fixture()
            fixture.defaults.set("recent", forKey: "tably.feed.order")
            fixture.model.isConfirmingDelete = true
            fixture.model.deletePreferences()
            #expect(fixture.defaults.string(forKey: "tably.feed.order") == nil)
            #expect(fixture.defaults.string(forKey: "tably.flags.installID") != nil)
            #expect(!fixture.model.isConfirmingDelete)
            #expect(fixture.model.deletedPreferences == 1)
            #expect(fixture.model.deleteFooter.hasPrefix("1 "))
        }

        @Test func choosingOnTurnsTheFlagOnForTheApp() throws {
            let fixture = try fixture()
            #expect(fixture.model.flags.states.map(\.key) == FeatureFlag.allCases.map(\.rawValue))
            fixture.model.flags.setChoice(.on, for: FeatureFlag.voices.rawValue)
            #expect(fixture.flags.isOn(.voices))
            #expect(
                fixture.defaults.dictionary(forKey: "tably.flags.overrides") as? [String: Bool]
                    == ["voices": true])
            fixture.model.flags.restoreDefaults()
            #expect(!fixture.flags.isOn(.voices))
        }
    }
#endif
