import Foundation
import TablyDomain

public enum Route: Hashable, Sendable {
    case publication(PublicationReference)
    case person(username: String)
    #if DEBUG
        case markdownPreview
    #endif
}
