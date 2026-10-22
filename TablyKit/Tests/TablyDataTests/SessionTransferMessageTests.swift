import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct SessionTransferMessageTests {
    @Test func aSessionTravelsWithItsExpiry() throws {
        let expiry = Date(timeIntervalSince1970: 1_792_587_605)
        let message = SessionTransferMessage(kind: .session, token: "abc", expiresAt: expiry)
        let decoded = try SessionTransferMessage.decoded(from: try message.encoded())
        #expect(decoded == message)
        #expect(try decoded.session() == StoredSession(token: "abc", expiresAt: expiry))
    }

    @Test(arguments: [
        (SessionTransferMessage.Kind.declined, TablyError.pairingDeclined),
        (.signedOut, .pairingSignedOut),
    ])
    func refusalsBecomeTheirOwnError(kind: SessionTransferMessage.Kind, expected: TablyError)
        throws
    {
        let decoded = try SessionTransferMessage.decoded(
            from: try SessionTransferMessage(kind: kind).encoded())
        #expect(throws: expected) { try decoded.session() }
    }

    @Test func anEmptyTokenOrBrokenDataFails() throws {
        #expect(throws: TablyError.pairingFailed) {
            try SessionTransferMessage(kind: .session, token: "").session()
        }
        #expect(throws: TablyError.pairingFailed) {
            try SessionTransferMessage.decoded(from: Data("nope".utf8))
        }
        let huge = Data(repeating: 65, count: SessionTransferMessage.maximumSize + 1)
        #expect(throws: TablyError.pairingFailed) {
            try SessionTransferMessage.decoded(from: huge)
        }
    }
}
