import Foundation
import TablyDomain

/// The content detail feature's lifecycle phase. The error itself lives in
/// ``ContentState/error`` (so a vote/compose failure can keep the already-loaded
/// thread visible while still surfacing the error), keeping this enum free of
/// associated values and trivially `Equatable`.
public enum ContentPhase: Sendable, Equatable {
    case idle
    case loading
    case loaded
    case submitting
    case failed
}

/// The content detail feature's pure state — the single source of truth mutated
/// only by ``ContentReducer``. `Sendable` + `Equatable` so it can be diffed in
/// tests and cross actor boundaries (the view-model owns it on the main actor).
public struct ContentState: Sendable, Equatable {
    public var phase: ContentPhase = .idle
    /// The root post being viewed (`/contents/[username]/[slug]`).
    public var root: Content? = nil
    /// The root's direct replies (`/contents/[username]/[slug]/children`).
    public var children: [Content] = []
    public var error: NebulaError? = nil
    /// True while a vote is awaiting the server, so a double-tap is ignored.
    public var voteInFlight: Bool = false

    public init() {}
}