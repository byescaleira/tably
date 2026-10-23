import FeatureCompose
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
        case "home":
            self = .section(.home)
        case "feed":
            self = .section(.feed)
        case "library":
            self = .section(.library)
        case "publish":
            self = AppSection.tabs.contains(.publish) ? .section(.publish) : .section(.home)
        case "settings":
            self = .section(.account)
        case "account":
            switch path {
            case "sign-in": self = .route(.signIn, in: .account)
            case "sign-up": self = .route(.signUp, in: .account)
            case "recovery": self = .route(.recovery(email: nil), in: .account)
            default: self = .section(.account)
            }
        #if DEBUG
            case "developer" where path == "markdown":
                self = .route(.markdownPreview, in: .account)
            case "developer" where path == "profile-editor":
                self = .route(.profileEditorPreview, in: .account)
            case "developer" where path == "email-confirmation":
                self = .route(.emailConfirmationPreview, in: .account)
            case "developer" where path == "delete-account":
                self = .route(.deletionPreview, in: .account)
            case "developer" where path == "compose-reply":
                self = .route(.compose(.reply(parentID: "preview", author: "filipe")), in: .home)
            case "developer" where path == "compose-post":
                self = .route(.compose(.newPost), in: .home)
            case "developer" where path == "drafts":
                self = .route(.tabNewsDrafts, in: .account)
            case "developer" where path == "compose-edit":
                self = .route(.compose(.edit(ComposeModel.editPreview)), in: .home)
            case "developer" where path == "compose-edit-missing":
                self = .route(.compose(.edit(ComposeModel.missingPreview)), in: .home)
            case "developer" where path == "draft-saved":
                self = .route(.compose(.edit(ComposeModel.savedGuidePreview)), in: .home)
            case "developer" where path == "own-profile":
                self = .route(.ownProfilePreview, in: .account)
            case "developer" where path == "voices":
                self = .route(.voices, in: .account)
            case "developer" where path == "home-sample":
                self = .route(.homePreview, in: .home)
            case "developer" where path == "compose-long":
                self = .route(
                    .compose(.reply(parentID: ComposeModel.longPreviewParent, author: "filipe")),
                    in: .home)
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

    static let reserved: Set<String> = [
        "account", "home", "feed", "publish", "library", "items", "settings", "developer",
    ]

    static func handles(_ url: URL) -> Bool {
        url.scheme == "tably"
    }
}
