import FeatureCore
import Foundation
import TablyDomain

enum DeepLink: Equatable {
    case section(AppSection)
    case route(Route, in: AppSection)

    init(url: URL) {
        guard url.scheme == "tably" else {
            self = .section(.home)
            return
        }
        let path = url.pathComponents.dropFirst().first
        switch url.host() {
        case "settings":
            self = .section(.settings)
        case "account":
            switch path {
            case "sign-in": self = .route(.signIn, in: .account)
            case "sign-up": self = .route(.signUp, in: .account)
            case "recovery": self = .route(.recovery(email: nil), in: .account)
            default: self = .section(.account)
            }
        #if DEBUG
            case "developer" where path == "markdown":
                self = .route(.markdownPreview, in: .settings)
            case "developer" where path == "profile-editor":
                self = .route(.profileEditorPreview, in: .settings)
            case "developer" where path == "email-confirmation":
                self = .route(.emailConfirmationPreview, in: .settings)
            case "developer" where path == "delete-account":
                self = .route(.deletionPreview, in: .settings)
        #endif
        default:
            if let username = url.host(), !username.isEmpty, !Self.reserved.contains(username),
                let route = TabNewsLink.route(path: [username] + (path.map { [$0] } ?? []))
            {
                self = .route(route, in: .home)
            } else {
                self = .section(.home)
            }
        }
    }

    static let reserved: Set<String> = ["account", "home", "items", "settings", "developer"]

    static func handles(_ url: URL) -> Bool {
        url.scheme == "tably"
    }
}
