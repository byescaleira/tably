import FeatureCore
import FeatureListen
import SwiftUI

struct ListenAccessory: ViewModifier {
    @Environment(ListenPlayer.self) private var player
    @Environment(TablyNavigation.self) private var navigation

    func body(content: Content) -> some View {
        @Bindable var player = player
        content
            #if os(iOS)
                .modifier(MiniPlayerAccessory(isEnabled: player.script != nil))
            #elseif os(macOS) || os(visionOS)
                .tabViewSidebarBottomBar {
                    if player.script != nil {
                        MiniPlayer().padding(.vertical, .spaceS)
                    }
                }
            #endif
            .sheet(isPresented: $player.isPresented) {
                PlayerScreen()
                    .environment(\.navigationSection, navigation.selectedSection)
            }
    }
}

#if os(iOS)
    private struct MiniPlayerAccessory: ViewModifier {
        let isEnabled: Bool

        func body(content: Content) -> some View {
            if #available(iOS 26.1, *) {
                content.tabViewBottomAccessory(isEnabled: isEnabled) { MiniPlayer() }
            } else {
                content.tabViewBottomAccessory {
                    if isEnabled { MiniPlayer() }
                }
            }
        }
    }
#endif
