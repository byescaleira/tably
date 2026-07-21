import Foundation
import TablyDomain

/// UDF actions dispatched to ``ProfileReducer``. Intent actions (`loadSelf`,
/// `loadPublic`, `beginEdit`, `editChanged`, `save`, `clearError`) are
/// triggered by the view-model; result actions (`loaded`, `saved`, `failed`)
/// are produced by the use-cases after the domain service call resolves.
public enum ProfileAction: Sendable, Equatable {
    // Intent
    case loadSelf
    case loadPublic(username: String)
    case beginEdit
    case editChanged(UpdateUserBody)
    case save(username: String)
    case clearError
    // Result
    case loaded(User, isSelf: Bool)
    case saved(User)
    case failed(NebulaError)
}