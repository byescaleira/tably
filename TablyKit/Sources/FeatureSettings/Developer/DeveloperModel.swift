#if DEBUG
    import FeatureCore
    import Foundation
    import Observation
    import TablyDomain

    @MainActor @Observable
    final class DeveloperModel {
        let flags: DeveloperFlagsModel
        let log: DeveloperLogModel
        let diagnostics: DeveloperDiagnosticsModel
        let bucket: Int
        private(set) var deletedPreferences = 0
        var isConfirmingDelete = false
        @ObservationIgnored private let defaults: UserDefaults
        @ObservationIgnored private let events: EventLog
        @ObservationIgnored private let domain: String?

        init(
            featureFlags: FeatureFlags, log: EventLog = .shared, defaults: UserDefaults = .standard,
            domain: String? = Bundle.main.bundleIdentifier
        ) {
            let flags = DeveloperFlagsModel(
                definitions: featureFlags.definitions, overrides: featureFlags.overrides,
                remote: { featureFlags.remoteValue($0) })
            self.flags = flags
            self.log = DeveloperLogModel(log: log)
            diagnostics = DeveloperDiagnosticsModel(log: log, flags: flags)
            self.defaults = defaults
            events = log
            self.domain = domain
            bucket = featureFlags.bucket
        }

        var deleteFooter: String {
            deletedPreferences > 0
                ? String(
                    appLocalized:
                        "\(deletedPreferences) preferences deleted. Quit and open Tably again to start fresh."
                )
                : String(
                    appLocalized:
                        "Deletes every Tably preference on this device except the rollout group. Posts, drafts and the account stay."
                )
        }

        func deletePreferences() {
            let stored = domain.flatMap { defaults.persistentDomain(forName: $0) } ?? [:]
            let keys = Self.preferenceKeys(in: stored.keys)
            for key in keys { defaults.removeObject(forKey: key) }
            flags.restoreDefaults()
            deletedPreferences = keys.count
            isConfirmingDelete = false
            events.notice("Preferences deleted \(count: keys.count)", category: "developer")
        }

        static func preferenceKeys(in keys: some Sequence<String>) -> [String] {
            keys.filter { $0.hasPrefix("tably.") && !kept.contains($0) }.sorted()
        }

        static let kept: Set<String> = ["tably.flags.installID"]
    }
#endif
