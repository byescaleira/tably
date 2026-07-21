import Foundation
import TablyDomain

// MARK: - Load rewards (current user)

/// Loads the authenticated user's record (for the "Recompensas" section —
/// `tabcoins`/`tabcash`). Returns the ``SettingsAction/rewardsLoaded`` result
/// (or ``SettingsAction/failed``) for the view-model to dispatch — the use-case
/// performs the domain call but never touches state directly.
public struct LoadRewardsUseCase: Sendable {
    private let users: any UserService
    public init(users: any UserService) { self.users = users }

    public func execute() async -> SettingsAction {
        do {
            let user = try await users.currentUser()
            return .rewardsLoaded(user)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Sign out (delete session)

/// Signs the user out by deleting the session. Returns
/// ``SettingsAction/signedOut`` (or ``SettingsAction/failed``) for the
/// view-model to dispatch.
public struct SignOutUseCase: Sendable {
    private let auth: any AuthService
    public init(auth: any AuthService) { self.auth = auth }

    public func execute() async -> SettingsAction {
        do {
            try await auth.deleteSession()
            return .signedOut
        } catch {
            return .failed(error)
        }
    }
}