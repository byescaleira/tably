import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct OnboardingScreen: View {
    @Environment(OnboardingModel.self) private var onboarding
    @Environment(SessionModel.self) private var session

    public init() {}

    public var body: some View {
        GuideSheet(
            index: onboarding.step.rawValue, count: OnboardingStep.allCases.count,
            isDismissible: false, back: back, primary: primary, secondary: secondary
        ) {
            OnboardingPage()
        }
    }

    private var back: (() -> Void)? {
        guard onboarding.canGoBack else { return nil }
        return { onboarding.back() }
    }

    private var primary: GuideAction {
        GuideAction(onboarding.primaryTitle) { onboarding.primary() }
    }

    private var secondary: GuideAction? {
        let title = onboarding.secondaryTitle(
            isSignedIn: session.isSignedIn, canSignIn: OnboardingModel.canSignIn)
        return title.map { GuideAction($0) { onboarding.finish(signIn: true) } }
    }
}

private struct OnboardingPage: View {
    @Environment(OnboardingModel.self) private var onboarding
    @Environment(SessionModel.self) private var session

    var body: some View {
        GuidePage(
            verbatim: onboarding.title, message: onboarding.message(isSignedIn: session.isSignedIn)
        ) {
            TablyAnimationView(onboarding.step.animation)
        }
    }
}
