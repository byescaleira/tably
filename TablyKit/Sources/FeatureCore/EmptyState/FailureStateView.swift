import SwiftUI
import TablyDesignSystem
import TablyDomain

extension TablyError {
    public var animation: TablyAnimation {
        self == .offline ? .offline : .trouble
    }
}

public struct FailureStateView: View {
    private let failure: TablyError?
    private let title: String
    private let message: String
    private let actionTitle: String
    private let action: () -> Void

    public init(
        _ failure: TablyError?, title: String, message: String, actionTitle: String,
        action: @escaping () -> Void
    ) {
        self.failure = failure
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        AnimatedEmptyStateView(
            failure?.animation ?? .trouble, title: title, description: message
        ) {
            Button(actionTitle, action: action).primaryButton()
        }
    }
}

public struct FailureRow: View {
    private let title: String?
    private let message: String
    private let retry: @MainActor () async -> Void

    public init(
        title: String? = nil, message: String, retry: @escaping @MainActor () async -> Void
    ) {
        self.title = title
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            VStack(alignment: .leading, spacing: .spaceHairline) {
                if let title {
                    Text(title).font(.rowTitle)
                }
                Text(message).font(.rowDetail).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            RetryButton(action: retry)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, .space2XS)
    }
}
