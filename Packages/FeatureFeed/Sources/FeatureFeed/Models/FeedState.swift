import Foundation
import TablyDomain

/// The feed's lifecycle phase. The error itself lives in ``FeedState/error``
/// (so a load-more failure can keep the already-loaded items visible while
/// still surfacing the error), keeping this enum free of associated values and
/// trivially `Equatable`.
public enum FeedPhase: Sendable, Equatable {
    case idle
    case loading
    case loaded
    case loadingMore
    case refreshing
    case failed
}

/// The feed's pure state — the single source of truth mutated only by
/// ``FeedReducer``. `Sendable` + `Equatable` so it can be diffed in tests and
/// cross actor boundaries (the view-model owns it on the main actor).
public struct FeedState: Sendable, Equatable {
    public var phase: FeedPhase = .idle
    public var items: [FeedItem] = []
    public var pagination: Pagination? = nil
    public var strategy: Strategy = .relevant
    public var error: NebulaError? = nil

    public init() {}

    /// Whether another page can be requested (a next page exists and no load is
    /// already in flight).
    public var hasMore: Bool { pagination?.hasMore ?? false }
}