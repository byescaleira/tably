import Foundation
import Observation
import SwiftUI
import TablyDomain

@MainActor @Observable
public final class FeatureFlags {
    public private(set) var remote: [String: RemoteFlag]
    public let overrides: FlagOverrides
    public let bucket: Int
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let source: (any RemoteFlagSource)?
    @ObservationIgnored private let log: EventLog

    public init(
        defaults: UserDefaults = .standard,
        overrides: FlagOverrides = FlagOverrides(prefix: "tably"),
        source: (any RemoteFlagSource)? = nil, log: EventLog = .shared
    ) {
        self.defaults = defaults
        self.log = log
        self.overrides = overrides
        self.source = source
        let installID = defaults.string(forKey: Key.installID) ?? UUID().uuidString
        defaults.set(installID, forKey: Key.installID)
        bucket = Self.bucket(for: installID)
        remote =
            (defaults.data(forKey: Key.remote)).flatMap {
                try? JSONDecoder().decode([String: RemoteFlag].self, from: $0)
            } ?? [:]
    }

    public func isOn(_ flag: FeatureFlag) -> Bool {
        #if !DEBUG
            if flag == .pro { return true }
        #endif
        #if DEBUG
            if let value = overrides.value(for: flag.rawValue) { return value }
        #endif
        return remoteValue(flag.rawValue) ?? flag.defaultValue
    }

    public func remoteValue(_ key: String) -> Bool? {
        remote[key].map { $0.isOn && bucket < $0.rollout }
    }

    public var definitions: [FlagDefinition] {
        FeatureFlag.allCases.map {
            FlagDefinition(key: $0.rawValue, title: $0.title, defaultValue: $0.defaultValue)
        }
    }

    public func override(_ flag: FeatureFlag, _ value: Bool?) {
        #if DEBUG
            overrides.set(value, for: flag.rawValue)
        #endif
    }

    public func refresh() async {
        guard let source else { return }
        let values: [String: RemoteFlag]
        do {
            values = try await source.fetch()
        } catch is CancellationError {
            return
        } catch {
            log.error("Remote flags failed \(error: error)", category: "flags")
            return
        }
        remote = values
        log.info("Remote flags loaded \(count: values.count)", category: "flags")
        if let data = try? JSONEncoder().encode(values) { defaults.set(data, forKey: Key.remote) }
    }

    static func bucket(for id: String) -> Int {
        var hash: UInt64 = 1_469_598_103_934_665_603
        for byte in id.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }
        return Int(hash % 100)
    }

    private enum Key {
        static let installID = "tably.flags.installID"
        static let remote = "tably.flags.remote"
    }
}

extension EnvironmentValues {
    @Entry public var featureFlags: FeatureFlags?
}

extension View {
    public func featureFlags(_ flags: FeatureFlags) -> some View {
        environment(flags).environment(\.featureFlags, flags)
    }
}
