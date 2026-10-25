import FeatureAccount
import FeatureCompose
import FeatureContent
import FeatureCore
import FeatureFeed
import FeatureHome
import FeatureListen
import FeatureSearch
import FeatureSources
import FeatureStore
import SwiftUI

struct RouteScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(TablyNavigation.self) private var navigation
    @Environment(LibraryState.self) private var library: LibraryState?
    @Environment(VoiceLibrary.self) private var voices
    @Environment(SourceLibrary.self) private var sources
    @Environment(TrendingState.self) private var trending
    @Environment(\.featureFlags) private var flags
    @Environment(StoreModel.self) private var store
    let route: Route

    private var summarizer: (any PostSummarizer)? {
        #if os(tvOS)
            return nil
        #else
            guard ProGate.isPro(store: store, flags: flags) else { return nil }
            #if DEBUG
                if SampleSummarizer.isRequested { return SampleSummarizer() }
            #endif
            return SystemSummarizer.available
        #endif
    }

    @ViewBuilder var body: some View {
        switch route {
        case .publication(let reference):
            ModelHost(
                ContentModel(
                    reference: reference, repositories: session.repositories,
                    isTranslationOn: { [flags] in flags?.isOn(.translation) != false },
                    session: session, library: library, terms: navigation.terms,
                    summarizer: summarizer,
                    previewOwner: Self.previewOwner)
            ) {
                ContentScreen()
            }
        case .person(let username):
            ModelHost(
                PersonModel(
                    username: username, repositories: session.repositories, library: library,
                    isOwnProfile: username == session.account?.person.username)
            ) {
                PersonScreen()
            }
        case .signIn:
            ModelHost(SignInModel(repositories: session.repositories)) { SignInScreen() }
        case .signUp:
            #if os(tvOS)
                ModelHost(SignInModel(repositories: session.repositories)) { SignInScreen() }
            #else
                ModelHost(SignUpModel()) { SignUpScreen() }
            #endif
        case .compose(let target):
            ModelHost(
                ComposeModel(target: target, repositories: session.repositories, session: session)
            ) {
                ComposeScreen()
            }
        case .drafts:
            ModelHost(PublishModel(repositories: session.repositories, session: session)) {
                PublishScreen()
            }
            .id(session.account?.person.id)
        case .tabNewsDrafts:
            ModelHost(
                DraftsModel(
                    repositories: session.repositories,
                    owner: session.account?.person.username ?? "")
            ) {
                DraftsScreen()
            }
        case .voices:
            ModelHost(VoicesModel(library: voices)) { VoicesScreen() }
        case .sources:
            ModelHost(
                ManageSourcesModel(
                    library: sources,
                    isPro: { [store, flags] in ProGate.isPro(store: store, flags: flags) })
            ) {
                ManageSourcesScreen()
            }
        case .article(let article):
            ModelHost(ArticleModel(article: article)) { ArticleScreen() }
        case .topic(let topic):
            ModelHost(TopicModel(topic: topic, state: trending, filters: library)) {
                TopicScreen()
            }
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
            case .homePreview:
                HomePreviewScreen()
            case .ownProfilePreview:
                ModelHost(
                    PersonModel(
                        username: "filipedeschamps", repositories: session.repositories,
                        isOwnProfile: true)
                ) {
                    PersonScreen()
                }
        #endif
        }
    }
}

extension RouteScreen {
    fileprivate static var previewOwner: String? {
        #if DEBUG
            UserDefaults.standard.string(forKey: "tably.developer.previewOwner")
        #else
            nil
        #endif
    }
}
