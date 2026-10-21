import Foundation

struct StoredSession: Codable, Equatable, Sendable {
    let token: String
    let expiresAt: Date?
}

protocol CredentialStore: Sendable {
    func read() -> StoredSession?
    func write(_ session: StoredSession)
    func delete()
}
