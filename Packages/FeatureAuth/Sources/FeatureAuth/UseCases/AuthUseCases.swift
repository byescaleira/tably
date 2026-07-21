import Foundation
import TablyDomain

// MARK: - Login

/// Creates a session from the current email/password. Returns the
/// ``AuthAction/sessionCreated`` result (or ``AuthAction/failed``) for the
/// view-model to dispatch — the use-case performs the domain call but never
/// touches state directly.
public struct LoginUseCase: Sendable {
    private let auth: any AuthService
    public init(auth: any AuthService) { self.auth = auth }

    public func execute(email: String, password: String) async -> AuthAction {
        do {
            let session = try await auth.createSession(email: email, password: password)
            return .sessionCreated(session)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Register

/// Registers a new user from the current email/password/username. Returns the
/// ``AuthAction/userCreated`` result (or ``AuthAction/failed``) for the
/// view-model to dispatch.
public struct RegisterUseCase: Sendable {
    private let users: any UserService
    public init(users: any UserService) { self.users = users }

    public func execute(email: String, password: String, username: String) async -> AuthAction {
        do {
            let user = try await users.createUser(email: email, password: password, username: username)
            return .userCreated(user)
        } catch {
            return .failed(error)
        }
    }
}