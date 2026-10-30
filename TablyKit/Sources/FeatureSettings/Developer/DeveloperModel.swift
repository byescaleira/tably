import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class DeveloperModel {
    public let flags: DeveloperFlagsModel
    public let log: DeveloperLogModel
    public let diagnostics: DeveloperDiagnosticsModel
    public private(set) var deletedPreferences = 0
    public var isConfirmingDelete = false
    @ObservationIgnored private let defaults: UserDefaults

    public init(
        featureFlags: FeatureFlags, log: EventLog = .shared, defaults: UserDefaults = .standard
    ) {
        let flags = DeveloperFlagsModel(
            definitions: featureFlags.definitions, overrides: featureFlags.overrides,
            remote: { featureFlags.remoteValue($0) })
        self.flags = flags
        self.log = DeveloperLogModel(log: log)
        diagnostics = DeveloperDiagnosticsModel(log: log, flags: flags)
        self.defaults = defaults
    }

    public var deleteFooter: String {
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

    public func deletePreferences() {
        let keys = Self.preferenceKeys(in: defaults.dictionaryRepresentation().keys)
        for key in keys { defaults.removeObject(forKey: key) }
        deletedPreferences = keys.count
        isConfirmingDelete = false
        EventLog.shared.notice("Preferences deleted \(count: keys.count)", category: "developer")
    }

    static func preferenceKeys(in keys: some Sequence<String>) -> [String] {
        keys.filter { $0.hasPrefix("tably.") && !kept.contains($0) }.sorted()
    }

    static let kept: Set<String> = ["tably.flags.installID"]
}
