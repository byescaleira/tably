import Foundation
import TablyDomain

struct CachedTopicCache: TopicCache {
    let cache: CacheStore
    let now: @Sendable () -> Date

    init(cache: CacheStore, now: @escaping @Sendable () -> Date = { .now }) {
        self.cache = cache
        self.now = now
    }

    func publications(for period: TopicPeriod) async -> (items: [Publication], savedAt: Date)? {
        guard let (data, date) = await cache.list(Self.key(period)),
            let items = try? JSONDecoder().decode([Publication].self, from: data)
        else { return nil }
        return (items, date)
    }

    func save(_ publications: [Publication], for period: TopicPeriod) async {
        guard let data = try? JSONEncoder().encode(publications) else { return }
        try? await cache.saveList(data, key: Self.key(period), kind: .topics, at: now())
    }

    private static func key(_ period: TopicPeriod) -> String { "topics.\(period.rawValue)" }
}
