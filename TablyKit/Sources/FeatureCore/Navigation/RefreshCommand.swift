import SwiftUI

extension View {
    public func refreshCommand(_ action: @escaping @MainActor () async -> Void) -> some View {
        modifier(RefreshCommand(action: action))
    }
}

private struct RefreshCommand: ViewModifier {
    @Environment(TablyNavigation.self) private var navigation: TablyNavigation?
    @Environment(\.navigationSection) private var section
    let action: @MainActor () async -> Void

    func body(content: Content) -> some View {
        content.onChange(of: navigation?.refreshCount(for: section) ?? 0) {
            Task { await action() }
        }
    }
}

extension FocusedValues {
    @Entry public var tablyNavigation: TablyNavigation?
    @Entry public var tablySession: SessionModel?
}
