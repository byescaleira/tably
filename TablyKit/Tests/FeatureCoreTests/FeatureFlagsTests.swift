import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct FeatureFlagsTests {
    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "FeatureFlagsTests.\(UUID().uuidString)"))
    }

    private func flags(
        source: (any RemoteFlagSource)? = nil,
        log: EventLog = EventLog(subsystem: "FeatureFlagsTests")
    ) throws -> FeatureFlags {
        let suite = "FeatureFlagsTests.\(UUID().uuidString)"
        return FeatureFlags(
            defaults: try #require(UserDefaults(suiteName: suite)),
            overrides: FlagOverrides(prefix: "tably", suiteName: suite), source: source, log: log)
    }

    @Test func logsTheRemoteFlagsItLoaded() async throws {
        let log = EventLog(subsystem: "FeatureFlagsTests", capacity: 10)
        let flags = try flags(source: FixedSource(rollout: 100), log: log)
        await flags.refresh()
        let entry = try #require(log.entries.last)
        #expect(entry.message == "Remote flags loaded 1")
        #expect(entry.category == "flags")
        #expect(entry.level == .info)
    }

    @Test func logsAFailureAndKeepsTheSavedValues() async throws {
        let log = EventLog(subsystem: "FeatureFlagsTests", capacity: 10)
        let flags = try flags(source: FailingSource(), log: log)
        await flags.refresh()
        let entry = try #require(log.entries.last)
        #expect(entry.message == "Remote flags failed Test 7")
        #expect(entry.level == .error)
        #expect(flags.isOn(.guides) == FeatureFlag.guides.defaultValue)
    }

    @Test func aCancelledRefreshLogsNothing() async throws {
        let log = EventLog(subsystem: "FeatureFlagsTests", capacity: 10)
        let flags = try flags(source: CancelledSource(), log: log)
        await flags.refresh()
        #expect(log.entries.isEmpty)
    }

    @Test func startsFromTheDefaultValue() throws {
        let flags = try flags()
        for flag in FeatureFlag.allCases {
            #expect(flags.isOn(flag) == flag.defaultValue)
        }
    }

    @Test func overrideWinsAndCanBeCleared() throws {
        let flags = try flags()
        flags.override(.guides, false)
        #expect(!flags.isOn(.guides))
        flags.override(.guides, nil)
        #expect(flags.isOn(.guides) == FeatureFlag.guides.defaultValue)
    }

    @Test func overridesLiveInTheSharedTablyKey() throws {
        let suite = "FeatureFlagsTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let flags = FeatureFlags(
            defaults: defaults, overrides: FlagOverrides(prefix: "tably", suiteName: suite))
        flags.override(.voices, true)
        #expect(
            defaults.dictionary(forKey: "tably.flags.overrides") as? [String: Bool] == [
                "voices": true
            ])
    }

    @Test func remoteValueIsNilWithoutARemoteFlag() throws {
        #expect(try flags().remoteValue(FeatureFlag.guides.rawValue) == nil)
    }

    @Test func definitionsMirrorEveryFlag() throws {
        let definitions = try flags().definitions
        #expect(definitions.map(\.key) == FeatureFlag.allCases.map(\.rawValue))
        #expect(definitions.map(\.defaultValue) == FeatureFlag.allCases.map(\.defaultValue))
    }

    @Test func remoteValueRespectsTheRollout() async throws {
        let off = try flags(source: FixedSource(rollout: 0))
        await off.refresh()
        #expect(!off.isOn(.guides))
        let on = try flags(source: FixedSource(rollout: 100))
        await on.refresh()
        #expect(on.isOn(.guides))
    }

    @Test func bucketIsStableAcrossLaunches() throws {
        let defaults = try defaults()
        let first = FeatureFlags(defaults: defaults, overrides: FlagOverrides(prefix: "test"))
            .bucket
        let second = FeatureFlags(defaults: defaults, overrides: FlagOverrides(prefix: "test"))
            .bucket
        #expect(first == second)
        #expect((0..<100).contains(first))
    }
}

private struct FixedSource: RemoteFlagSource {
    let rollout: Int

    func fetch() async throws -> [String: RemoteFlag] {
        [FeatureFlag.guides.rawValue: RemoteFlag(isOn: true, rollout: rollout)]
    }
}

private struct FailingSource: RemoteFlagSource {
    func fetch() async throws -> [String: RemoteFlag] {
        throw NSError(domain: "Test", code: 7)
    }
}

private struct CancelledSource: RemoteFlagSource {
    func fetch() async throws -> [String: RemoteFlag] {
        throw CancellationError()
    }
}
