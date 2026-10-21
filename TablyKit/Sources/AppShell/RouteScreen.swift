import FeatureContent
import FeatureCore
import FeatureFeed
import FeatureHome
import SwiftUI

struct RouteScreen: View {
    @Environment(SessionModel.self) private var session
    let route: Route

    @ViewBuilder var body: some View {
        switch route {
        case .item(let id):
            ModelHost(ItemEditorModel(id: id, repositories: session.repositories)) {
                ItemEditorScreen()
            }
        case .publication(let reference):
            ModelHost(ContentModel(reference: reference, repositories: session.repositories)) {
                ContentScreen()
            }
        case .person(let username):
            ModelHost(PersonModel(username: username, repositories: session.repositories)) {
                PersonScreen()
            }
        #if DEBUG
            case .markdownPreview:
                MarkdownPreviewScreen()
        #endif
        }
    }
}
