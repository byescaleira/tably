import SwiftUI
import TablyDesignSystem

public struct FieldFooter: View {
    let message: AttributedString
    let error: String?

    public init(message: String, error: String?) {
        self.message = AttributedString(message)
        self.error = error
    }

    public init(message: AttributedString, error: String?) {
        self.message = message
        self.error = error
    }

    public var body: some View {
        if let error {
            Label(error, systemImage: "exclamationmark.circle")
                .foregroundStyle(.negative)
                .onAppear { AccessibilityNotification.Announcement(error).post() }
        } else {
            Text(message)
        }
    }
}

public struct CharacterCounter: View {
    let text: String
    let label: String
    let isOverLimit: Bool

    public init(text: String, label: String, isOverLimit: Bool = false) {
        self.text = text
        self.label = label
        self.isOverLimit = isOverLimit
    }

    public var body: some View {
        Text(text)
            .font(.rowDetail)
            .foregroundStyle(isOverLimit ? Color.negative : Color.secondary)
            .monospacedDigit()
            .contentTransition(.numericText())
            .accessibilityLabel(label)
    }
}
