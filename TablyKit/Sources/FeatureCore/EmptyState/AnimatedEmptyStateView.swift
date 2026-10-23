import SwiftUI
import TablyDesignSystem

public struct AnimatedEmptyStateView<Actions: View>: View {
    private let animation: TablyAnimation
    private let title: Text
    private let description: Text
    private let actions: Actions

    public init<S: StringProtocol>(
        _ animation: TablyAnimation, title: S, description: S,
        @ViewBuilder actions: () -> Actions
    ) {
        self.animation = animation
        self.title = Text(title)
        self.description = Text(description)
        self.actions = actions()
    }

    public var body: some View {
        ContentUnavailableView {
            VStack(spacing: .spaceInset) {
                TablyAnimationView(animation)
                    .frame(maxWidth: .emptyAnimationWidth)
                    .accessibilityHidden(true)
                title.font(.titleMedium)
            }
        } description: {
            description.fixedSize(horizontal: false, vertical: true)
        } actions: {
            actions
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }
}
