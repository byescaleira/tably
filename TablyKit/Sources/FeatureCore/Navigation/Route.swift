import Foundation
import TablyDomain

public enum Route: Hashable, Sendable {
    case publication(PublicationReference)
    case person(username: String)
    case signIn
    case signUp
    #if DEBUG
        case markdownPreview
    #endif
}
