import Foundation
import TablyDomain

/// The settings screen's lifecycle phase. The error itself lives in
/// ``SettingsState/error`` (so a sign-out failure can keep the already-loaded
/// rewards visible while still surfacing the error), keeping this enum free of
/// associated values and trivially `Equatable`.
public enum SettingsPhase: Sendable, Equatable {
    case idle
    case loading
    case loaded
    case signingOut
    case failed
}

/// The settings screen's pure state — the single source of truth mutated only
/// by ``SettingsReducer``. `Sendable` + `Equatable` so it can be diffed in tests
/// and cross actor boundaries (the view-model owns it on the main actor).
///
/// `environment` is the feature's view of the selected ``TablyEnvironment``. The
/// actual wiring (rebuilding the networking stack on switch) happens at the app
/// composition root; the feature only exposes state + the switch intent so the
/// UI can render a picker and report the user's choice upward.
public struct SettingsState: Sendable, Equatable {
    public var phase: SettingsPhase = .idle
    public var user: User? = nil
    public var environment: TablyEnvironment = .production
    public var error: NebulaError? = nil

    public init() {}

    public init(environment: TablyEnvironment) {
        self.environment = environment
    }
}