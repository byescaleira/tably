import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct MiniPlayer: View {
    @Environment(ListenPlayer.self) private var player
    @Environment(\.appTint) private var appTint
    #if os(iOS)
        @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    #endif

    public init() {}

    private var isInline: Bool {
        #if os(iOS)
            placement == .inline
        #else
            false
        #endif
    }

    public var body: some View {
        HStack(spacing: .spaceM) {
            Button {
                player.isPresented = true
            } label: {
                HStack(spacing: .spaceM) {
                    Image(systemName: "headphones")
                        .font(.icon(.s, weight: .semibold))
                        .foregroundStyle(appTint)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: .spaceHairline) {
                        Text(player.nowPlayingTitle).font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        if !isInline {
                            Text(player.subtitle).font(.caption).foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: .spaceS)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("listen.mini")
            .accessibilityHint(Text(player.subtitle))
            Button {
                player.toggle()
            } label: {
                MiniPlayerIcon(title: player.playTitle, symbol: player.playSymbol)
            }
            .contentTransition(.symbolEffect(.replace))
            if !isInline {
                Button {
                    player.next()
                } label: {
                    MiniPlayerIcon(title: player.nextTitle, symbol: "forward.fill")
                }
            }
        }
        .font(.icon(.s))
        .tint(.primary)
        .padding(.horizontal, .spaceM)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .contextMenu {
            Button(player.stopTitle, systemImage: "xmark") { player.stop() }
        }
    }
}

private struct MiniPlayerIcon: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .labelStyle(.iconOnly)
            .frame(minWidth: .rowHeight, minHeight: .rowHeight)
            .contentShape(.rect)
    }
}
