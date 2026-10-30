import SwiftUI
import TablyDesignSystem

public struct SettingsRow<Destination: View>: View {
    private let title: LocalizedStringKey
    private let symbol: String
    private let color: Color
    private let value: String?
    private let destination: Destination

    public init(
        _ title: LocalizedStringKey, symbol: String, color: Color, value: String? = nil,
        @ViewBuilder destination: () -> Destination
    ) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.value = value
        self.destination = destination()
    }

    public var body: some View {
        DisclosureLink(id: symbol) {
            destination
        } label: {
            IconRow(title, symbol: symbol, color: color, value: value)
        }
    }
}

public struct SettingsPage<Content: View>: View {
    private let title: LocalizedStringKey
    private let content: Content

    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        Group {
            #if os(macOS)
                Form { content }.formStyle(.grouped)
            #else
                AdaptiveList { content }
            #endif
        }
        .emphasisTitle(title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

public struct SettingsRouteRow: View {
    private let title: LocalizedStringKey
    private let symbol: String
    private let color: Color
    private let action: () -> Void

    public init(
        _ title: LocalizedStringKey, symbol: String, color: Color, action: @escaping () -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: .spaceM) {
                IconRow(title, symbol: symbol, color: color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
