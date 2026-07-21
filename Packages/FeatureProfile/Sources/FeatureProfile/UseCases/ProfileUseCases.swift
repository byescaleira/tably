import Foundation
import TablyDomain

// MARK: - Load profile

/// Loads a profile. `loadSelf` calls `UserService.currentUser` (the
/// authenticated user); `loadPublic` calls `UserService.getUser` (a public
/// profile). Returns the ``ProfileAction/loaded`` result (or
/// ``ProfileAction/failed``) for the view-model to dispatch — the use-case
/// performs the domain call but never touches state directly.
public struct LoadProfileUseCase: Sendable {
    private let users: any UserService
    public init(users: any UserService) { self.users = users }

    /// `GET /user` — the authenticated user's own profile.
    public func loadSelf() async -> ProfileAction {
        do {
            let user = try await users.currentUser()
            return .loaded(user, isSelf: true)
        } catch {
            return .failed(error)
        }
    }

    /// `GET /users/[username]` — a public profile.
    public func loadPublic(username: String) async -> ProfileAction {
        do {
            let user = try await users.getUser(username: username)
            return .loaded(user, isSelf: false)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Update profile

/// Persists the edit buffer via `UserService.updateUser`. Returns the
/// ``ProfileAction/saved`` result (or ``ProfileAction/failed``) for the
/// view-model to dispatch — the use-case performs the domain call but never
/// touches state directly.
public struct UpdateProfileUseCase: Sendable {
    private let users: any UserService
    public init(users: any UserService) { self.users = users }

    /// `PATCH /users/[username]` with the edit buffer.
    public func execute(body: UpdateUserBody, username: String) async -> ProfileAction {
        do {
            let user = try await users.updateUser(body, username: username)
            return .saved(user)
        } catch {
            return .failed(error)
        }
    }
}