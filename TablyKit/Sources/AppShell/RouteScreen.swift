import FeatureAccount
import FeatureCompose
import FeatureContent
import FeatureCore
import FeatureFeed
import SwiftUI

struct RouteScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(\.featureFlags) private var flags
    let route: Route

    @ViewBuilder var body: some View {
        switch route {
        case .publication(let reference):
            ModelHost(
                ContentModel(
                    reference: reference, repositories: session.repositories,
                    isTranslationOn: { [flags] in flags?.isOn(.translation) != false },
                    session: session)
            ) {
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
        case .compose(let target):
            ModelHost(
                ComposeModel(target: target, repositories: session.repositories, session: session)
            ) {
                ComposeScreen()
            }
        case .tabNewsDrafts:
            ModelHost(DraftsModel(repositories: session.repositories)) { DraftsScreen() }
        case .editProfile:
            ModelHost(ProfileEditorModel(session: session)) { ProfileEditorScreen() }
        case .recovery(let email):
            ModelHost(RecoveryModel(repositories: session.repositories, email: email)) {
                RecoveryScreen()
            }
        #if DEBUG
            case .markdownPreview:
                MarkdownPreviewScreen()
            case .profileEditorPreview:
                ModelHost(ProfileEditorModel(session: session, account: .sample)) {
                    ProfileEditorScreen()
                }
            case .emailConfirmationPreview:
                ModelHost(ProfileEditorModel.confirmationSample(session: session)) {
                    ProfileEditorScreen()
                }
            case .deletionPreview:
                DeletionGuidePreview()
        #endif
        }
    }
}
