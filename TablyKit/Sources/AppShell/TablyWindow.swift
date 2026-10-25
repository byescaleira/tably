import FeatureCore
import SwiftUI
import TablyDomain

@MainActor
public struct TablyWindow {
    public let session: SessionModel
    public let navigation: TablyNavigation
    public let library: LibraryState
    public let voices: VoiceLibrary
    public let player: ListenPlayer
    public let onboarding: OnboardingModel
    public let guides: GuideProgress
    public let sources: SourceLibrary
    public let trending: TrendingState
    public let saved: SavedLibrary

    public init(provider: any RepositoryProvider) {
        let repositories = provider.repositories
        session = SessionModel(repositories: repositories)
        navigation = TablyNavigation()
        library = LibraryState(
            store: repositories.library, safety: repositories.safety, filters: repositories.filters)
        voices = VoiceLibrary(store: repositories.voices, engine: repositories.speech)
        player = ListenPlayer(library: voices)
        onboarding = OnboardingModel()
        guides = GuideProgress()
        sources = SourceLibrary(store: repositories.sources, reader: repositories.sourceReader)
        saved = SavedLibrary(
            store: repositories.saved, offline: repositories.offline,
            publications: repositories.publications)
        trending = TrendingState(
            publications: repositories.publications, cache: repositories.topics, sources: sources)
    }
}

extension View {
    public func tablyWindow(_ window: TablyWindow) -> ModifiedContent<Self, TablyWindowEnvironment>
    {
        modifier(TablyWindowEnvironment(window: window))
    }
}

public struct TablyWindowEnvironment: ViewModifier {
    let window: TablyWindow

    public func body(content: Content) -> some View {
        content.environment(window.session)
            .environment(window.navigation)
            .environment(window.library)
            .environment(window.voices)
            .environment(window.player)
            .environment(window.onboarding)
            .environment(window.guides)
            .environment(window.sources)
            .environment(window.trending)
            .environment(window.saved)
            .environment(\.savedImageFiles, window.saved.imageFiles)
            .task { await window.saved.load() }
            .task { await window.library.load() }
    }
}
