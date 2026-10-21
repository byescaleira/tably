import SwiftUI
import TablyDesignSystem

public struct RetryButton: View {
    private let action: @MainActor () async -> Void

    public init(action: @escaping @MainActor () async -> Void) {
        self.action = action
    }

    public var body: some View {
        Button {
            Task { await action() }
        } label: {
            Label("Try Again", systemImage: "arrow.clockwise")
                .frame(minHeight: .rowHeight)
                .contentShape(.rect)
        }
    }
}
