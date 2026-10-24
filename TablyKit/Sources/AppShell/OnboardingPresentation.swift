import FeatureCore
import FeatureGuides
import SwiftUI

struct OnboardingPresentation: ViewModifier {
    @Environment(OnboardingModel.self) private var onboarding
    @Environment(LaunchProgress.self) private var launch
    @Environment(TablyNavigation.self) private var navigation

    func body(content: Content) -> some View {
        @Bindable var onboarding = onboarding
        content
            .onChange(of: launch.isDismissed, initial: true) { _, isDismissed in
                onboarding.offer(isLaunchDismissed: isDismissed)
            }
            .sheet(isPresented: $onboarding.isPresented, onDismiss: closed) {
                OnboardingScreen()
            }
    }

    private func closed() {
        guard onboarding.takeSignInRequest() else { return }
        navigation.selectedSection = .settings
        #if !os(tvOS)
            navigation.present(.signIn)
        #endif
    }
}
