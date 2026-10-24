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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    public init() {}

    @ViewBuilder
    public var body: some View {
        @Bindable var navigation = navigation
        TabView(selection: $navigation.selectedSection) {
            ForEach(AppSection.tabs) { section in
                Tab(
                    section.title,
                    systemImage: section == .account ? session.accountSymbol : section.systemImage,
                    value: section, role: section.role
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
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            navigation.fit(width: $0)
        }
        .onChange(of: dynamicTypeSize.isAccessibilitySize, initial: true) { _, isLarge in
            navigation.fit(isAccessibilitySize: isLarge)
        }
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
        .modifier(UpdateRecommendation())
    }
}
