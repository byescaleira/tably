import Foundation
import TablyDomain

public enum Route: Hashable, Sendable {
    case item(id: String?)
    case publication(PublicationReference)
    #if DEBUG
        case markdownPreview
    #endif
}
