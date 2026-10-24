import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class GuideProgress {
    public private(set) var done: Set<Guide>
    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let ids = defaults.stringArray(forKey: Key.done) ?? []
        done = Set(ids.compactMap(Guide.init(rawValue:)))
    }

    public func isDone(_ guide: Guide) -> Bool {
        done.contains(guide)
    }

    public func complete(_ guide: Guide) {
        guard done.insert(guide).inserted else { return }
        defaults.set(done.map(\.rawValue).sorted(), forKey: Key.done)
    }

    public func overview(flags: FeatureFlags?, isTV: Bool = Guide.isTV) -> GuideOverview {
        GuideOverview(
            guides: Guide.allCases.filter { $0.isAvailable(flags: flags, isTV: isTV) }, done: done)
    }

    private enum Key {
        static let done = "tably.guides.done"
    }
}

public struct GuideOverview: Equatable, Sendable {
    public let guides: [Guide]
    public let done: Set<Guide>

    public init(guides: [Guide], done: Set<Guide>) {
        self.guides = guides
        self.done = done.intersection(guides)
    }

    public var total: Int { guides.count }
    public var doneCount: Int { done.count }
    public var isComplete: Bool { doneCount == total }
    public var fraction: Double { total == 0 ? 0 : Double(doneCount) / Double(total) }
    public var next: Guide? { guides.first { !done.contains($0) } }

    public var remainingMinutes: Int {
        guides.filter { !done.contains($0) }.map(\.minutes).reduce(0, +)
    }

    public var categories: [GuideCategory] {
        GuideCategory.allCases.filter { !guides(in: $0).isEmpty }
    }

    public func guides(in category: GuideCategory) -> [Guide] {
        guides.filter { $0.category == category }
    }

    public func doneCount(in category: GuideCategory) -> Int {
        guides(in: category).filter(done.contains).count
    }

    public func isDone(_ guide: Guide) -> Bool {
        done.contains(guide)
    }

    public var progressTitle: String {
        String(appLocalized: "\(doneCount) of \(total) guides done")
    }

    public var remainingText: String {
        isComplete
            ? String(appLocalized: "Come back whenever you want a refresher.")
            : String(appLocalized: "About \(remainingMinutes) min left")
    }

    public func countText(in category: GuideCategory) -> String {
        String(appLocalized: "\(doneCount(in: category)) of \(guides(in: category).count)")
    }

    public func startAccessibilityLabel(_ guide: Guide) -> String {
        String(appLocalized: "Start \(guide.title)")
    }

    public func countAccessibilityLabel(in category: GuideCategory) -> String {
        String(appLocalized: "\(doneCount(in: category)) of \(guides(in: category).count) done")
    }

    public func startTitle(_ guide: Guide) -> String {
        String(appLocalized: "Start · \(guide.minutes) min")
    }

    public var nextTitle: String { String(appLocalized: "Next for You") }
    public var completeTitle: String { String(appLocalized: "Every guide done") }
}
