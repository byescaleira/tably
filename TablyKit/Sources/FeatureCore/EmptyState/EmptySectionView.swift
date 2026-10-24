import SwiftUI
import TablyDesignSystem

public struct EmptySectionView: View {
    private let animation: TablyAnimation
    private let title: Text
    private let message: Text?

    public init(
        _ title: LocalizedStringKey, message: LocalizedStringKey? = nil, animation: TablyAnimation
    ) {
        self.title = Text(title)
        self.message = message.map { Text($0) }
        self.animation = animation
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, message: S? = nil, animation: TablyAnimation) {
        self.title = Text(title)
        self.message = message.map { Text($0) }
        self.animation = animation
    }

    public var body: some View {
        VStack(spacing: .spaceM) {
            TablyAnimationView(animation)
                .frame(maxWidth: .emptyAnimationWidth)
                .accessibilityHidden(true)
            VStack(spacing: .spaceXS) {
                title.font(.titleMedium)
                if let message {
                    message.font(.rowDetail).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, .spaceM)
    }
}
