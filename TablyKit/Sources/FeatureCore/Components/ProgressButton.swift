import SwiftUI
import TablyDesignSystem

public struct ProgressButton: View {
    @Environment(\.appTint) private var appTint
    private let title: String
    private let systemImage: String?
    private let workingLabel: String
    private let isWorking: Bool
    private let isEnabled: Bool
    private let action: @MainActor () async -> Void

    public init(
        _ title: String, systemImage: String? = nil, workingLabel: String, isWorking: Bool,
        isEnabled: Bool, action: @escaping @MainActor () async -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.workingLabel = workingLabel
        self.isWorking = isWorking
        self.isEnabled = isEnabled
        self.action = action
    }

    public var body: some View {
        Button {
            Task { await action() }
        } label: {
            ZStack {
                Group {
                    if let systemImage {
                        Label(title, systemImage: systemImage).labelStyle(.iconOnly)
                    } else {
                        Text(title)
                    }
                }
                .opacity(isWorking ? 0 : 1)
                if isWorking { ProgressView() }
            }
        }
        .prominentButton()
        .tint(isEnabled || isWorking ? appTint : .disabled)
        .disabled(!isEnabled || isWorking)
        .accessibilityLabel(isWorking ? workingLabel : title)
    }
}
