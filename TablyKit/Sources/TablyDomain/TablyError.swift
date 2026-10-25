import Foundation

public enum TablyError: Error, LocalizedError, Equatable, Sendable {
    case onFetch, onSave, onRemove
    case invalidInput(String)
    case missingRecord
    case persistence(String)
    case offline
    case sessionExpired
    case invalidCredentials
    case accountNotActivated
    case notAllowed
    case tooManyRequests
    case serverUnavailable
    case usernameUnavailable
    case linkExpired
    case emailUnavailable
    case pairingDeclined
    case pairingSignedOut
    case pairingFailed
    case voteLimit
    case notEnoughTabcoins
    case ownContent
    case titleInUse
    case publishingBlocked
    case rejected(String)
    case badRequest(String)
    case damagedDownload
    case notEnoughSpace
    case noFeedFound
    case unreadableFeed
    case sourceExists

    public var errorDescription: String? {
        switch self {
        case .onFetch: String(appLocalized: "Couldn't load the data. Try again.")
        case .onSave: String(appLocalized: "Couldn't save. Check the fields and try again.")
        case .onRemove: String(appLocalized: "Couldn't delete. Check the linked records.")
        case .invalidInput(let message), .persistence(let message), .rejected(let message),
            .badRequest(let message):
            message
        case .missingRecord: String(appLocalized: "This record no longer exists. Refresh the list.")
        case .offline: String(appLocalized: "You're offline. Check your connection and try again.")
        case .sessionExpired: String(appLocalized: "Your session ended. Sign in again to continue.")
        case .invalidCredentials: String(appLocalized: "The email or password doesn't match.")
        case .accountNotActivated:
            String(appLocalized: "Your account isn't active yet. Open the link we emailed you.")
        case .notAllowed: String(appLocalized: "Your account can't do this.")
        case .tooManyRequests:
            String(appLocalized: "Too many attempts. Wait a moment and try again.")
        case .serverUnavailable:
            String(appLocalized: "TabNews isn't responding right now. Try again in a few minutes.")
        case .usernameUnavailable: String(appLocalized: "This username isn't available.")
        case .linkExpired:
            String(appLocalized: "This link expired or was already used. Ask for a new one.")
        case .emailUnavailable: String(appLocalized: "This email is already in use.")
        case .pairingDeclined: String(appLocalized: "Sign-in was canceled on the iPhone.")
        case .pairingSignedOut:
            String(appLocalized: "Sign in to Tably on that iPhone first, then try again.")
        case .pairingFailed:
            String(
                appLocalized:
                    "Couldn't connect to the iPhone. Keep both on the same network and try again.")
        case .voteLimit:
            String(appLocalized: "You've rated this too many times. Try again in 72 hours.")
        case .notEnoughTabcoins:
            String(appLocalized: "You don't have enough tabcoins to rate this.")
        case .ownContent: String(appLocalized: "You can't rate your own content.")
        case .titleInUse:
            String(
                appLocalized:
                    "You already have a post that starts like this. Change the beginning of the title."
            )
        case .damagedDownload:
            String(appLocalized: "The download arrived damaged. Try again.")
        case .notEnoughSpace:
            String(
                appLocalized: "There isn't enough space on this device. Free some up and try again."
            )
        case .noFeedFound:
            String(
                appLocalized: "This address has no RSS or Atom feed. Try the feed's own address.")
        case .unreadableFeed:
            String(appLocalized: "Couldn't read this feed. Check the address and try again.")
        case .sourceExists: String(appLocalized: "This source is already in your list.")
        case .publishingBlocked:
            String(
                appLocalized:
                    "TabNews blocks new posts while recent ones of yours are rated as not relevant. Delete those first."
            )
        }
    }
}
