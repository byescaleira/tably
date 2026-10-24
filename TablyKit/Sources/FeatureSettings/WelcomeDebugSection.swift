import FeatureCore
import SwiftUI
import TablyDesignSystem

struct WelcomeDebugSection: View {
    @Environment(OnboardingModel.self) private var onboarding: OnboardingModel?
    @State private var showsAllTips = false

    var body: some View {
        #if DEBUG
            Section {
                if let onboarding {
                    Button {
                        onboarding.show()
                    } label: {
                        IconRow(
                            "Show Welcome", symbol: "hand.wave", color: RetroColor.tangerine.color)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    TablyTips.showAllOnNextLaunch()
                    showsAllTips = true
                } label: {
                    IconRow(
                        "Show All Tips on Next Launch", symbol: "lightbulb",
                        color: RetroColor.mustard.color)
                }
                .buttonStyle(.plain)
                .disabled(showsAllTips)
            } footer: {
                if showsAllTips {
                    Text("Every tip shows up the next time Tably opens.")
                }
            }
        #endif
    }
}
