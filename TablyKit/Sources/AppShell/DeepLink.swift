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
        case "items":
            self = .route(.item(id: path == "new" ? nil : path), in: .home)
        case "settings":
            self = .section(.settings)
        #if DEBUG
            case "developer" where path == "markdown":
                self = .route(.markdownPreview, in: .settings)
        #endif
        default:
            if let username = url.host(), !username.isEmpty, !Self.reserved.contains(username),
                let slug = path, !slug.isEmpty
            {
                self = .route(
                    .publication(PublicationReference(username: username, slug: slug)), in: .home)
            } else {
                self = .section(.home)
            }
        }
    }

    static let reserved: Set<String> = ["items", "settings", "developer"]

    static func handles(_ url: URL) -> Bool {
        url.scheme == "tably"
    }
}
