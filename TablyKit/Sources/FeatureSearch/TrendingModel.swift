import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class TrendingModel {
    static let periodKey = "tably.trending.period"
    public static let scaleRange = 1.0...2.8
    public static let accessibilityScaleRange = 1.0...1.6
    public static let highlightedCount = 5

    public let state: TrendingState
    @ObservationIgnored private let filters: LibraryState?
    public var period: TopicPeriod {
        didSet { defaults.set(period.rawValue, forKey: Self.periodKey) }
    }
    @ObservationIgnored private let defaults: UserDefaults

    public init(
        state: TrendingState, filters: LibraryState? = nil, defaults: UserDefaults = .standard
    ) {
        self.state = state
        self.filters = filters
        self.defaults = defaults
        period =
            defaults.string(forKey: Self.periodKey).flatMap(TopicPeriod.init(rawValue:)) ?? .week
    }

    public var snapshot: TrendingSnapshot? { state.snapshots[period] }
    public var topics: [Topic] {
        let topics = snapshot?.topics ?? []
        guard let filters, filters.filters(.trending) else { return topics }
        return topics.filter { !filters.isMuted($0.title, in: .trending) }
    }

    public func muteTitle(_ topic: Topic) -> String {
        String(appLocalized: "Mute “\(topic.title)”")
    }

    public func mute(_ topic: Topic) async {
        await filters?.mute(topic.title)
    }
    public var failure: TablyError? { state.failure(period) }
    public var isLoading: Bool { snapshot == nil && failure == nil }
    public var isEmpty: Bool { snapshot != nil && topics.isEmpty }
    public var isRefreshing: Bool { state.loading.contains(period) }

    public func start() async {
        await state.refreshIfStale(period)
    }

    public func refresh() async {
        await state.load(period)
    }

    public func reference(of topic: Topic) -> TopicReference {
        TopicReference(key: topic.key, title: topic.title, period: period)
    }

    public func scale(of topic: Topic, isAccessibilitySize: Bool) -> Double {
        TopicRanking.scale(
            of: topic, in: topics,
            range: isAccessibilitySize ? Self.accessibilityScaleRange : Self.scaleRange)
    }

    public enum Tier: Sendable {
        case highlighted, regular
    }

    public func tier(of topic: Topic) -> Tier {
        rank(of: topic) < Self.highlightedCount ? .highlighted : .regular
    }

    public static func weight(of scale: Double) -> Int {
        scale > 1.8 ? 3 : scale > 1.3 ? 2 : 1
    }

    public func arranged(isAccessibilitySize: Bool) -> [Topic] {
        let topics = isLoading ? examples : topics
        guard !isAccessibilitySize else { return topics }
        var arranged: [Topic] = []
        for (index, topic) in topics.enumerated() {
            if index.isMultiple(of: 2) {
                arranged.append(topic)
            } else {
                arranged.insert(topic, at: 0)
            }
        }
        return arranged
    }

    public func symbol(of topic: Topic, isAccessibilitySize: Bool) -> String? {
        isAccessibilitySize ? nil : TopicSymbol.symbol(for: topic.key)
    }

    public func rank(of topic: Topic) -> Int {
        let shown = isLoading ? examples : topics
        return shown.firstIndex(of: topic) ?? shown.count
    }

    public var examples: [Topic] {
        ["Swift", "IA", "Linux", "Carreira", "Python", "Open Source", "Segurança", "Go", "Web"]
            .enumerated().map { index, title in
                Topic(key: title, title: title, relevance: Double(9 - index), count: 2)
            }
    }

    public var title: String { String(appLocalized: "Trending") }
    public var periodMenuTitle: String { String(appLocalized: "Period") }
    public var periodTitle: String { Self.title(of: period) }
    public var periodLabel: String { String(appLocalized: "Period: \(periodTitle)") }

    public static func title(of period: TopicPeriod) -> String {
        switch period {
        case .day: String(appLocalized: "24 Hours")
        case .week: String(appLocalized: "7 Days")
        case .month: String(appLocalized: "30 Days")
        }
    }

    public func label(of topic: Topic) -> String {
        String(appLocalized: "\(topic.title), in \(Self.posts(topic.count))")
    }

    public static func posts(_ count: Int) -> String {
        String(appLocalized: "\(count) posts")
    }

    public var footer: String? {
        guard let snapshot else { return nil }
        let posts = Self.posts(snapshot.postCount)
        let articles = String(appLocalized: "\(snapshot.articleCount) articles")
        let base: String
        switch period {
        case .day:
            base = String(appLocalized: "From \(posts) and \(articles) in the last 24 hours.")
        case .week:
            base = String(appLocalized: "From \(posts) and \(articles) in the last 7 days.")
        case .month:
            base = String(appLocalized: "From \(posts) and \(articles) in the last 30 days.")
        }
        guard let savedAt = snapshot.savedAt,
            let age = PublicationSummary.age(of: savedAt, now: state.currentDate)
        else { return base }
        return base + " " + String(appLocalized: "Saved \(age).")
    }

    public var emptyTitle: String { String(appLocalized: "No Trends Yet") }

    public var emptyDescription: String {
        String(appLocalized: "Too few posts in this period. Try a longer one.")
    }

    public var failureTitle: String {
        failure == .offline
            ? String(appLocalized: "No connection")
            : String(appLocalized: "Couldn't load the trends")
    }

    public var failureMessage: String { failure?.errorDescription ?? "" }
    public var retryTitle: String { String(appLocalized: "Try Again") }
}
