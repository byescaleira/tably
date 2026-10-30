import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct GuideProgressTests {
    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "guides-\(UUID().uuidString)"))
    }

    private func flags(pro: Bool = false, voices: Bool = false) throws -> FeatureFlags {
        let suite = "guides-\(UUID().uuidString)"
        let flags = FeatureFlags(
            defaults: try #require(UserDefaults(suiteName: suite)),
            overrides: FlagOverrides(prefix: "tably", suiteName: suite))
        flags.override(.pro, pro)
        flags.override(.voices, voices)
        return flags
    }

    @Test func listenNeedsProAndVoicesAndTheTVReadsOnly() throws {
        let off = try flags()
        let on = try flags(pro: true, voices: true)
        #expect(!Guide.listen.isAvailable(flags: off, isTV: false))
        #expect(Guide.listen.isAvailable(flags: on, isTV: false))
        #expect(!Guide.listen.isAvailable(flags: on, isTV: true))
        #expect(!Guide.publish.isAvailable(flags: on, isTV: true))
        #expect(!Guide.participate.isAvailable(flags: on, isTV: true))
        #expect(Guide.tabcoins.isAvailable(flags: on, isTV: true))
    }

    @Test func completingAGuideMovesNextAndIsKept() throws {
        let defaults = try freshDefaults()
        let progress = GuideProgress(defaults: defaults)
        let overview = progress.overview(flags: try flags(), isTV: false)
        #expect(overview.doneCount == 0)
        #expect(overview.next == .tour)
        #expect(overview.total == Guide.allCases.count - 1)
        progress.complete(.tour)
        progress.complete(.tour)
        let after = progress.overview(flags: try flags(), isTV: false)
        #expect(after.doneCount == 1)
        #expect(after.next == .tabcoins)
        #expect(after.doneCount(in: .start) == 1)
        #expect(after.remainingMinutes == overview.remainingMinutes - Guide.tour.minutes)
        #expect(GuideProgress(defaults: defaults).isDone(.tour))
    }

    @Test func hiddenGuidesDontCount() throws {
        let progress = GuideProgress(defaults: try freshDefaults())
        progress.complete(.listen)
        let overview = progress.overview(flags: try flags(), isTV: false)
        #expect(overview.doneCount == 0)
        #expect(!overview.guides.contains(.listen))
    }

    @Test func everyGuideDoneHasNoNext() throws {
        let progress = GuideProgress(defaults: try freshDefaults())
        let flags = try flags()
        for guide in progress.overview(flags: flags, isTV: true).guides {
            progress.complete(guide)
        }
        let overview = progress.overview(flags: flags, isTV: true)
        #expect(overview.isComplete)
        #expect(overview.next == nil)
        #expect(overview.fraction == 1)
        #expect(overview.categories == [.start, .reading, .joiningIn, .personalize, .data])
        #expect(overview.guides(in: .joiningIn) == [.safety])
    }

    @Test func offlineFailuresShowTheOfflineAnimation() {
        #expect(TablyError.offline.animation == .offline)
        #expect(TablyError.serverUnavailable.animation == .trouble)
    }
}
