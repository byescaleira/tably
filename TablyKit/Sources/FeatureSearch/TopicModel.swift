import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class TopicModel {
    public let topic: TopicReference
    public let state: TrendingState
    @ObservationIgnored private let filters: LibraryState?

    public init(topic: TopicReference, state: TrendingState, filters: LibraryState? = nil) {
        self.topic = topic
        self.state = state
        self.filters = filters
    }

    public var items: [TrendingItem] {
        let items = state.snapshots[topic.period]?.items(of: topic.key) ?? []
        guard let filters, filters.filters(.trending) else { return items }
        return items.filter { item in
            switch item {
            case .publication(let publication):
                filters.isVisible(publication.reference)
                    && !filters.isMuted(publication.title ?? "", in: .trending)
            case .article(let article): !filters.isMuted(article.title, in: .trending)
            }
        }
    }

    public var now: Date { state.currentDate }
    public var title: String { topic.title }
    public var symbol: String? { TopicSymbol.symbol(for: topic.key) }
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
