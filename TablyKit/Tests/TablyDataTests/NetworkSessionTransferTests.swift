import Foundation
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct NetworkSessionTransferTests {
    private let expiry = Date.distantFuture

    private func transfer(
        signedIn: Bool, verify: @escaping @Sendable () async throws -> Void = {}
    ) -> (NetworkSessionTransfer, SessionStore, MemoryCredentialStore) {
        let credentials = MemoryCredentialStore(
            signedIn ? StoredSession(token: "abc", expiresAt: nil) : nil)
        let session = SessionStore(credentials: credentials)
        return (NetworkSessionTransfer(session: session, verify: verify), session, credentials)
    }

    private func message(token: String = "new") throws -> Data {
        try SessionTransferMessage(kind: .session, token: token, expiresAt: expiry).encoded()
    }

    @Test func theIPhoneSharesOnlyAnApprovedSession() async {
        let (signedIn, _, _) = transfer(signedIn: true)
        #expect(
            await signedIn.reply(approve: true)
                == SessionTransferMessage(kind: .session, token: "abc", expiresAt: nil))
        #expect(await signedIn.reply(approve: false) == SessionTransferMessage(kind: .declined))
        let (signedOut, _, _) = transfer(signedIn: false)
        #expect(await signedOut.reply(approve: true) == SessionTransferMessage(kind: .signedOut))
    }

    @Test func theIPhoneRefusesWhenNobodyCanAnswer() async {
        let (signedOut, _, _) = transfer(signedIn: false)
        #expect(await signedOut.admission() == SessionTransferMessage(kind: .signedOut))
        let (signedIn, _, _) = transfer(signedIn: true)
        #expect(await signedIn.admission() == SessionTransferMessage(kind: .declined))
        let events = await signedIn.events()
        #expect(await signedIn.admission() == nil)
        _ = events
    }

    @Test func theTVAnnouncesTheSessionOnlyAfterCheckingIt() async throws {
        let box = SessionBox()
        let (tv, session, credentials) = transfer(signedIn: false) {
            await box.record(await box.session?.announced)
        }
        await box.set(session)
        try await tv.adopt(try message())
        #expect(await box.seen == [.signedOut])
        #expect(await session.announced == .signedIn)
        #expect(credentials.read() == StoredSession(token: "new", expiresAt: expiry))
    }

    @Test(arguments: [
        (TablyError.pairingFailed, TablyError.pairingFailed), (.offline, .offline),
        (.serverUnavailable, .pairingFailed),
    ])
    func aSessionThatFailsTheCheckLeavesQuietly(failure: TablyError, expected: TablyError)
        async throws
    {
        let (tv, session, credentials) = transfer(signedIn: false) { throw failure }
        await #expect(throws: expected) { try await tv.adopt(try message()) }
        #expect(await session.announced == .signedOut)
        #expect(credentials.read() == nil)
    }

    @Test func aRefusalStoresNothing() async throws {
        let (tv, _, credentials) = transfer(signedIn: false)
        let declined = try SessionTransferMessage(kind: .declined).encoded()
        await #expect(throws: TablyError.pairingDeclined) { try await tv.adopt(declined) }
        #expect(credentials.read() == nil)
    }
}

private actor SessionBox {
    var session: SessionStore?
    var seen: [SessionState?] = []

    func set(_ session: SessionStore) {
        self.session = session
    }

    func record(_ state: SessionState?) {
        seen.append(state)
    }
}
