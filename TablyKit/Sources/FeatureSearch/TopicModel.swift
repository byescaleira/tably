import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class TopicModel {
    public let topic: TopicReference
    public let state: TrendingState

    public init(topic: TopicReference, state: TrendingState) {
        self.topic = topic
        self.state = state
    }

    public var items: [TrendingItem] {
        state.snapshots[topic.period]?.items(of: topic.key) ?? []
    }

    public var now: Date { state.currentDate }
    public var title: String { topic.title }
    public var isLoading: Bool { state.snapshots[topic.period] == nil }

    public func start() async {
        await state.refreshIfStale(topic.period)
    }

    public func summary(of publication: Publication) -> PublicationSummary {
        PublicationSummary(publication, now: now)
    }

    public var header: String {
        let period = TrendingModel.title(of: topic.period)
        return TrendingModel.posts(items.count) + " · " + period
    }

    public var emptyTitle: String { String(appLocalized: "Nothing Here Now") }

    public var emptyDescription: String {
        String(appLocalized: "This topic is no longer among the trends of this period.")
    }
}
