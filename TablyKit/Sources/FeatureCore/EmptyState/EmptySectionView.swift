import SwiftUI
import TablyDesignSystem

public struct EmptySectionView: View {
    private let animation: TablyAnimation
    private let title: Text

    public init(_ title: LocalizedStringKey, animation: TablyAnimation) {
        self.title = Text(title)
        self.animation = animation
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, animation: TablyAnimation) {
        self.title = Text(title)
        self.animation = animation
    }

    public var body: some View {
        VStack(spacing: .spaceM) {
            TablyAnimationView(animation)
                .frame(maxWidth: .emptyAnimationWidth)
                .accessibilityHidden(true)
            title.font(.titleMedium)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, .spaceM)
    }
}
