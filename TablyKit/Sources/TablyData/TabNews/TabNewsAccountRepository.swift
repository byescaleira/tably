import Foundation
import TablyAPI
import TablyDomain

struct TabNewsAccountRepository: AccountRepository {
    let gateway: TabNewsGateway
    let session: SessionStore

    func sessionStates() async -> AsyncStream<SessionState> {
        await session.states()
    }

    func currentAccount() async throws -> Account? {
        guard await session.token() != nil else { return nil }
        do {
            return try account(await gateway.read(TabNewsRoutes.currentUser()).value)
        } catch TablyError.sessionExpired {
            return nil
        }
    }

    func signIn(email: String, password: String) async throws -> Account {
        let response = try await gateway.write(
            try TabNewsRoutes.createSession(email: email, password: password))
        if response.session == nil, let token = response.value.token {
            await session.store(token: token, expiresAt: response.value.expiresAt)
        }
        do {
            return try account(await gateway.read(TabNewsRoutes.currentUser()).value)
        } catch {
            await session.clear()
            throw error
        }
    }

    func signOut() async throws {
        #if os(tvOS)
            await session.clear()
        #else
            if await session.token() != nil {
                do {
                    _ = try await gateway.write(TabNewsRoutes.deleteSession())
                } catch is CancellationError {
                    await session.clear()
                    throw CancellationError()
                } catch {}
            }
            await session.clear()

        #endif
    }

    func signUp(username: String, email: String, password: String) async throws {
        _ = try await gateway.write(
            try TabNewsRoutes.createUser(username: username, email: email, password: password))
    }

    func activate(token: String) async throws {
        _ = try await gateway.write(try TabNewsRoutes.activate(tokenId: token))
    }

    func confirmEmail(token: String) async throws {
        _ = try await gateway.write(try TabNewsRoutes.confirmEmail(tokenId: token))
    }

    func requestPasswordReset(email: String) async throws {
        _ = try await gateway.write(try TabNewsRoutes.requestRecovery(.email(email)))
    }

    func resetPassword(token: String, password: String) async throws {
        _ = try await gateway.write(
            try TabNewsRoutes.resetPassword(tokenId: token, password: password))
        await session.clear()
    }

    func updateProfile(_ changes: ProfileChanges) async throws -> Account {
        let current = try account(await gateway.read(TabNewsRoutes.currentUser()).value)
        guard !changes.isEmpty else { return current }
        let body = UserUpdateBody(
            username: changes.username, email: changes.email, description: changes.bio,
            notifications: changes.notifications)
        return try account(
            await gateway.write(
                try TabNewsRoutes.updateUser(username: current.person.username, body)
            ).value)
    }

    private func account(_ payload: UserPayload) throws -> Account {
        guard let account = TabNewsConversion.account(payload) else {
            throw TablyError.missingRecord
        }
        return account
    }
}
