import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain
import TipKit

struct ContentListenItem: ToolbarContent {
    @Environment(ContentModel.self) private var content
    @Environment(ListenPlayer.self) private var player: ListenPlayer?
    @Environment(\.featureFlags) private var flags
    @Environment(\.pro) private var pro
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section

    private var playsThisPost: Bool { player?.isPlaying(content.reference) == true }

    var body: some ToolbarContent {
        #if !os(tvOS)
            if let player, content.canListen, flags?.isOn(.voices) == true {
                ToolbarItem(placement: .primaryAction) {
                    Button(
                        playsThisPost ? content.pauseTitle : content.listenTitle,
                        systemImage: playsThisPost ? "pause" : "headphones"
                    ) {
                        ListenTip().invalidate(reason: .actionPerformed)
                        pro.perform {
                            guard let script = content.makeSpeechScript() else { return }
                            Task {
                                if await !player.start(script) { open(.voices, in: section) }
                            }
                        }
                    }
                    .accessibilityValue(pro.requirement)
                    .contentTransition(.symbolEffect(.replace))
                    .tint(Color.primary)
                    .popoverTip(ListenTip())
                }
                FixedToolbarSpacer(placement: .primaryAction)
            }
        #endif
    }
}

struct ListenPreparation: ViewModifier {
    @Environment(ContentModel.self) private var content
    @Environment(ListenPlayer.self) private var player: ListenPlayer?
    @Environment(\.featureFlags) private var flags
    @Environment(\.pro) private var pro

    func body(content view: Content) -> some View {
        view.task(
            id: ListenPreparationKey(isReady: content.canListen, title: content.displayedTitle)
        ) {
            guard let player, pro.isPro, flags?.isOn(.voices) == true,
                let script = content.makeSpeechScript()
            else { return }
            await player.prepare(script)
        }
    }
}

private struct ListenPreparationKey: Hashable {
    let isReady: Bool
    let title: String
}
