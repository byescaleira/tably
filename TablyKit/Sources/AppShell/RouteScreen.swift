import FeatureAccount
import FeatureContent
import FeatureCore
import FeatureFeed
import SwiftUI

struct RouteScreen: View {
    @Environment(SessionModel.self) private var session
    let route: Route

    @ViewBuilder var body: some View {
        switch route {
        case .publication(let reference):
            ModelHost(ContentModel(reference: reference, repositories: session.repositories)) {
                ContentScreen()
            }
        case .person(let username):
            ModelHost(PersonModel(username: username, repositories: session.repositories)) {
                PersonScreen()
            }
        case .signIn:
            ModelHost(SignInModel(repositories: session.repositories)) { SignInScreen() }
        case .signUp:
            ModelHost(SignUpModel(repositories: session.repositories)) { SignUpScreen() }
        case .recovery(let email):
            ModelHost(RecoveryModel(repositories: session.repositories, email: email)) {
                RecoveryScreen()
            }
        #if DEBUG
            case .markdownPreview:
                MarkdownPreviewScreen()
        #endif
        }
    }
}
