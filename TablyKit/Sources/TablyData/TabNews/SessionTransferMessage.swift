import Foundation
import TablyDomain

struct SessionTransferMessage: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case session, declined, signedOut
    }

    static let maximumSize = 4096

    let kind: Kind
    var token: String?
    var expiresAt: Date?

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    static func decoded(from data: Data) throws -> SessionTransferMessage {
        guard data.count <= maximumSize else { throw TablyError.pairingFailed }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let message = try? decoder.decode(SessionTransferMessage.self, from: data) else {
            throw TablyError.pairingFailed
        }
        return message
    }

    func session() throws -> StoredSession {
        switch kind {
        case .session:
            guard let token, !token.isEmpty else { throw TablyError.pairingFailed }
            return StoredSession(token: token, expiresAt: expiresAt)
        case .declined: throw TablyError.pairingDeclined
        case .signedOut: throw TablyError.pairingSignedOut
        }
    }
}
