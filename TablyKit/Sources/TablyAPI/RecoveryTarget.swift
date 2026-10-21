import Foundation

public enum RecoveryTarget: Equatable, Sendable {
    case email(String)
    case username(String)

    var body: RecoveryBody {
        switch self {
        case .email(let email): RecoveryBody(email: email, username: nil)
        case .username(let username): RecoveryBody(email: nil, username: username)
        }
    }
}

struct RecoveryBody: Encodable, Sendable {
    let email: String?
    let username: String?
}
