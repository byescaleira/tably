import FeatureCore
import FeatureGuides
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct MainScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(TablyNavigation.self) private var navigation
    @Environment(LaunchProgress.self) private var launch
    @Environment(LibraryState.self) private var library
    @Environment(\.featureFlags) private var flags
    @Environment(\.locale) private var locale
    public init() {}

    @ViewBuilder
    public var body: some View {
        @Bindable var navigation = navigation
        TabView(selection: $navigation.selectedSection) {
            ForEach(AppSection.tabs) { section in
                Tab(
                    section.title,
                    systemImage: section.systemImage, value: section, role: section.role
                ) {
                    SectionStack(section: section)
                }
            }
        }
        .id(locale.identifier)
        .tabViewStyle(.sidebarAdaptable)
        .modifier(ListenAccessory())
        .blockGuides()
        .termsGuides()
        .overlay {
            if !launch.isDismissed {
                SplashScreen(progress: launch.fraction, status: launch.status)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.4), value: launch.isDismissed)
        .sheet(item: $navigation.guide) { GuideScreen($0) }
        .environment(\.showGuide, ShowGuideAction { navigation.guide = $0 })
        .modifier(ReadingLayoutFit())
        .environment(
            \.open,
            TablyDestination { route, section in
                navigation.open(route, in: section)
            }
        )
        .environment(
            \.openURL,
            OpenURLAction { url in
                guard let route = TabNewsLink.route(for: url) else { return .systemAction }
                navigation.open(route, in: navigation.selectedSection)
                return .handled
            }
        )
        .onChange(of: session.isRestored, initial: true) { _, isRestored in
            if isRestored { launch.finish(.session) }
        }
        .onChange(of: library.isReady, initial: true) { _, isReady in
            if isReady { launch.finish(.library) }
        }
        .task(id: launch.isComplete) {
            try? await Task.sleep(for: launch.isComplete ? .milliseconds(600) : .seconds(8))
            launch.dismiss()
        }
        .focusedSceneValue(\.tablyNavigation, navigation)
        .focusedSceneValue(\.tablySession, session)
        #if os(macOS)
            .frame(minWidth: 720, minHeight: 560)
        #endif
        .modifier(DeepLinks())
        .modifier(SessionSheets())
        .modifier(OnboardingPresentation())
        .modifier(ProPresentation())
        .modifier(UpdateRecommendation())
        .readsLayoutContext()
    }
}

private struct ReadingLayoutFit: ViewModifier {
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.layoutContext) private var context

    func body(content: Content) -> some View {
        content.onChange(of: context, initial: true) { _, context in
            navigation.fit(context)
        }
    }
}
