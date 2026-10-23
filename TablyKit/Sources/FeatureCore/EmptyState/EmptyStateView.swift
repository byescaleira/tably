import SwiftUI
import TablyDesignSystem

public struct EmptyStateView<Example: View>: View {
    private let title: Text
    private let description: Text
    private let actionTitle: Text?
    private let action: (() -> Void)?
    private let example: Example

    public init(
        title: LocalizedStringKey, description: LocalizedStringKey,
        actionTitle: LocalizedStringKey? = nil, action: (() -> Void)? = nil,
        @ViewBuilder example: () -> Example
    ) {
        self.title = Text(title)
        self.description = Text(description)
        self.actionTitle = actionTitle.map { Text($0) }
        self.action = action
        self.example = example()
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(
        title: S, description: S, actionTitle: S? = nil, action: (() -> Void)? = nil,
        @ViewBuilder example: () -> Example
    ) {
        self.title = Text(title)
        self.description = Text(description)
        self.actionTitle = actionTitle.map { Text($0) }
        self.action = action
        self.example = example()
    }

    public var body: some View {
        ContentUnavailableView {
            VStack(spacing: .spaceInset) {
                GuideExample(background: Color.secondary.opacity(.opacityFill)) { example }
                    .accessibilityHidden(true)
                title.font(.titleMedium)
            }
        } description: {
            description
        } actions: {
            if let actionTitle, let action {
                Button(action: action) { actionTitle }.primaryButton()
            }
        }
    }
}
