import Foundation
import Synchronization
import TablyAPI
import TablyDomain
import Testing

@testable import TablyData

struct SessionStoreTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func store(_ stored: StoredSession? = nil) -> (SessionStore, MemoryCredentialStore) {
        let credentials = MemoryCredentialStore(stored)
        return (SessionStore(credentials: credentials, now: { [now] in now }), credentials)
    }

    @Test func startsSignedOutWithoutAToken() async {
        let (session, _) = store()
        #expect(await session.state == .signedOut)
        #expect(await session.token() == nil)
    }

    @Test func keepsTheTokenFromANewCookie() async {
        let (session, credentials) = store()
        await session.apply(.set(token: "abc", expiresAt: now.addingTimeInterval(60)))
        #expect(await session.token() == "abc")
        #expect(await session.state == .signedIn)
        #expect(credentials.read()?.token == "abc")
    }

    @Test func forgetsATokenPastItsExpiry() async {
        let (session, credentials) = store(
            StoredSession(token: "old", expiresAt: now.addingTimeInterval(-1)))
        #expect(await session.token() == nil)
        #expect(credentials.read() == nil)
    }

    @Test func sharesOnlyASessionStillValid() async {
        let valid = StoredSession(token: "abc", expiresAt: now.addingTimeInterval(60))
        #expect(await store(valid).0.storedSession() == valid)
        let (expired, _) = store(StoredSession(token: "old", expiresAt: now.addingTimeInterval(-1)))
        #expect(await expired.storedSession() == nil)
        #expect(await store().0.storedSession() == nil)
    }

    @Test func aStagedTokenWaitsToBeAnnounced() async {
        let (session, _) = store()
        await session.stage(token: "abc", expiresAt: nil)
        #expect(await session.token() == "abc")
        #expect(await session.announced == .signedOut)
        await session.publish()
        #expect(await session.announced == .signedIn)
    }

    @Test func aTokenWithoutExpiryStays() async {
        let (session, _) = store(StoredSession(token: "abc", expiresAt: nil))
        #expect(await session.token() == "abc")
    }

    @Test(arguments: [true, false])
    func aClearedCookieOrAnExpiredSessionSignsOut(byCookie: Bool) async {
        let (session, credentials) = store(StoredSession(token: "abc", expiresAt: nil))
        if byCookie { await session.apply(.cleared) } else { await session.expire(token: "abc") }
        #expect(await session.state == .signedOut)
        #expect(credentials.read() == nil)
    }

    @Test func announcesOnlyRealChanges() async {
        let (session, _) = store()
        var iterator = await session.states().makeAsyncIterator()
        #expect(await iterator.next() == .signedOut)
        await session.apply(.set(token: "a", expiresAt: nil))
        await session.apply(.set(token: "b", expiresAt: nil))
        await session.apply(.cleared)
        #expect(await iterator.next() == .signedIn)
        #expect(await iterator.next() == .signedOut)
    }

    @Test func aTokenThatRunsOutAnnouncesTheSignOut() async {
        let clock = Clock(now)
        let credentials = MemoryCredentialStore(
            StoredSession(token: "abc", expiresAt: now.addingTimeInterval(60)))
        let session = SessionStore(credentials: credentials, now: { clock.now })
        var iterator = await session.states().makeAsyncIterator()
        #expect(await iterator.next() == .signedIn)
        clock.advance(by: 61)
        #expect(await session.token() == nil)
        #expect(await iterator.next() == .signedOut)
    }

    @Test func anOldRequestDoesNotEndANewerSession() async {
        let (session, _) = store(StoredSession(token: "new", expiresAt: nil))
        await session.expire(token: "old")
        #expect(await session.token() == "new")
    }
}

final class Clock: Sendable {
    private let current: Mutex<Date>

    init(_ date: Date) {
        current = Mutex(date)
    }

    var now: Date { current.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        current.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}
