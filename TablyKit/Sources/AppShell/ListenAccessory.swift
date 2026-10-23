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
                .tabViewBottomAccessory(isEnabled: player.script != nil) {
                    MiniPlayer()
                }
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
