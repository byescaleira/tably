import Foundation
import Synchronization

public enum TopicPeriod: String, CaseIterable, Identifiable, Sendable, Codable {
    case day, week, month

    public var id: String { rawValue }

    public var interval: TimeInterval {
        switch self {
        case .day: 86_400
        case .week: 604_800
        case .month: 2_592_000
        }
    }

    public var refreshInterval: TimeInterval {
        switch self {
        case .day: 900
        case .week: 1_800
        case .month: 3_600
        }
    }

    public var pageLimit: Int {
        switch self {
        case .day: 3
        case .week: 10
        case .month: 20
        }
    }
}

public struct Topic: Hashable, Sendable, Identifiable {
    public var key: String
    public var title: String
    public var relevance: Double
    public var count: Int

    public init(key: String, title: String, relevance: Double, count: Int) {
        self.key = key
        self.title = title
        self.relevance = relevance
        self.count = count
    }

    public var id: String { key }
}

public struct TopicReference: Hashable, Sendable, Codable {
    public var key: String
    public var title: String
    public var period: TopicPeriod

    public init(key: String, title: String, period: TopicPeriod) {
        self.key = key
        self.title = title
        self.period = period
    }
}

public struct TopicDocument: Hashable, Sendable {
    public var id: String
    public var text: String
    public var weight: Double

    public init(id: String, text: String, weight: Double) {
        self.id = id
        self.text = text
        self.weight = weight
    }
}

public protocol TopicCache: Sendable {
    func publications(for period: TopicPeriod) async -> (items: [Publication], savedAt: Date)?
    func save(_ publications: [Publication], for period: TopicPeriod) async
}

public final class MemoryTopicCache: TopicCache {
    private let state = Mutex([TopicPeriod: ([Publication], Date)]())

    public init() {}

    public func publications(for period: TopicPeriod) async -> (
        items: [Publication], savedAt: Date
    )? {
        state.withLock { $0[period].map { (items: $0.0, savedAt: $0.1) } }
    }

    public func save(_ publications: [Publication], for period: TopicPeriod) async {
        state.withLock { $0[period] = (publications, .now) }
    }
}
