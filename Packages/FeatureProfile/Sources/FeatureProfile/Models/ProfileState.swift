import Foundation
import TablyDomain

/// The profile feature's lifecycle phase. The error itself lives in
/// ``ProfileState/error`` (so a save failure can keep the already-loaded
/// profile visible while still surfacing the error), keeping this enum free of
/// associated values and trivially `Equatable`.
public enum ProfilePhase: Sendable, Equatable {
    case idle
    case loading
    case loaded
    case saving
    case failed
}

/// The profile's pure state — the single source of truth mutated only by
/// ``ProfileReducer``. `Sendable` + `Equatable` so it can be diffed in tests
/// and cross actor boundaries (the view-model owns it on the main actor).
///
/// `isSelf` distinguishes the authenticated user's own profile (`GET /user`)
/// from a public profile (`GET /users/[username]`); only the self profile may
/// be edited. ``editBuffer`` holds the in-progress ``UpdateUserBody`` populated
/// by ``ProfileAction/beginEdit`` and flushed by ``ProfileAction/save``.
public struct ProfileState: Sendable, Equatable {
    public var phase: ProfilePhase = .idle
    public var user: User? = nil
    public var isSelf: Bool = false
    public var editBuffer: UpdateUserBody = UpdateUserBody()
    public var error: NebulaError? = nil

    public init() {}
}