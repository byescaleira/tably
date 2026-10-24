import Foundation
import TablyDomain

public enum Route: Hashable, Sendable {
    case publication(PublicationReference)
    case person(username: String)
    case signIn
    case signUp
    case recovery(email: String?)
    case editProfile
    case compose(ComposeTarget)
    case drafts
    case tabNewsDrafts
    case voices
    case sources
    case article(SourceArticle)
    case topic(TopicReference)
    #if DEBUG
        case markdownPreview
        case profileEditorPreview
        case emailConfirmationPreview
        case deletionPreview
        case ownProfilePreview
        case homePreview
    #endif

    public var isSheet: Bool {
        switch self {
        case .signIn, .signUp, .recovery, .compose: true
        default: false
        }
    }
}
