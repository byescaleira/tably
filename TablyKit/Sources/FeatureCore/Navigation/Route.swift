import Foundation

public enum Route: Hashable, Sendable {
    case item(id: String?)
    #if DEBUG
        case markdownPreview
    #endif
}
