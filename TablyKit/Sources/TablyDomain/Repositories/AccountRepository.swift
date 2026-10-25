import Foundation

public protocol AccountRepository: Sendable {
    func sessionStates() async -> AsyncStream<SessionState>
    func currentAccount() async throws -> Account?
    func signIn(email: String, password: String) async throws -> Account
    func signOut() async throws
    func signUp(username: String, email: String, password: String) async throws
    func activate(token: String) async throws
    func confirmEmail(token: String) async throws
    func requestPasswordReset(email: String) async throws
    func resetPassword(token: String, password: String) async throws
    func updateProfile(_ changes: ProfileChanges) async throws -> Account
}
