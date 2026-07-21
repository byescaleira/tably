import Foundation
import TablyDomain

/// UDF actions dispatched to ``SettingsReducer``. Intent actions (`loadRewards`,
/// `switchEnvironment`, `signOut`, `clearError`) are triggered by the view-model;
/// result actions (`rewardsLoaded`, `signedOut`, `failed`) are produced by the
/// use-cases after the domain service call resolves.
public enum SettingsAction: Sendable {
    // Intent
    case loadRewards
    case switchEnvironment(TablyEnvironment)
    case signOut
    case clearError
    // Result
    case rewardsLoaded(User)
    case signedOut
    case failed(NebulaError)
}