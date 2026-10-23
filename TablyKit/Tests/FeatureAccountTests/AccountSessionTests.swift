import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureAccount

@MainActor
struct AccountSessionTests {
    @Test func startsSignedOutWithAnInvitation() async throws {
        let stub = StubAccount()
        let session = SessionModel(repositories: try stub.repositories())
        let account = AccountModel(session: session)
        await session.apply(.signedOut)
        #expect(account.phase == .signedOut)
        #expect(session.generation == 0)
        #expect(!session.hasExpired)
        #expect(!account.invitationMessage.isEmpty)
    }

    @Test func aStoredSessionLoadsTheAccountWithoutReloadingTheFeed() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        let account = AccountModel(session: session)
        await session.apply(.signedIn)
        #expect(account.phase == .signedIn(username: "filipe"))
        #expect(account.username == "filipe")
        #expect(session.generation == 0)
    }

    @Test func signingInReloadsTheFeed() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        await session.apply(.signedOut)
        await session.apply(.signedIn)
        #expect(session.generation == 1)
        #expect(session.account?.person.username == "filipe")
    }

    @Test func aFailedAccountOffersRetry() async throws {
        let stub = StubAccount()
        stub.currentResult = .failure(.offline)
        let session = SessionModel(repositories: try stub.repositories())
        let account = AccountModel(session: session)
        await session.apply(.signedIn)
        #expect(account.phase == .failed(.offline))
        #expect(account.failureMessage == TablyError.offline.errorDescription)
        stub.currentResult = .success(StubAccount.account("ana"))
        await account.retry()
        #expect(account.phase == .signedIn(username: "ana"))
    }

    @Test func signingOutAsksFirstAndDoesNotWarn() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        let account = AccountModel(session: session)
        await session.apply(.signedIn)
        account.confirmSignOut()
        #expect(account.isConfirmingSignOut)
        #expect(account.signOutGuideMessage.contains("filipe"))
        await account.signOut()
        #expect(!account.isConfirmingSignOut)
        #expect(stub.signOutCalls == 1)
        await session.apply(.signedOut)
        #expect(!session.hasExpired)
        #expect(account.phase == .signedOut)
        #expect(session.generation == 1)
    }

    @Test func anEndedSessionWarnsAndCanOpenSignIn() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        await session.apply(.signedIn)
        await session.apply(.signedOut)
        #expect(session.hasExpired)
        #expect(session.account == nil)
        session.closeExpiry(signIn: true)
        #expect(!session.hasExpired)
        #expect(session.takeSignInRequest())
        #expect(!session.takeSignInRequest())
    }

    @Test func followsTheSessionStream() async throws {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        let session = SessionModel(repositories: try stub.repositories())
        let observing = Task { await session.observe() }
        while !session.isSignedIn {
            stub.send(.signedIn)
            await Task.yield()
        }
        observing.cancel()
        #expect(session.isSignedIn)
    }
}
