import ByescaleiraAnimation
import SwiftUI
import TablyDesignSystem
import TablyResource

public enum TablyAnimation: String, CaseIterable, Sendable {
    case account
    case block
    case conversation
    case done
    case editor
    case launch
    case offline
    case posts
    case privacy
    case pro
    case search
    case tabcash
    case tabcoins
    case trouble
    case voices
}

public struct TablyAnimationView: View {
    private let animation: TablyAnimation
    private let loops: Bool
    private let isStill: Bool

    public init(_ animation: TablyAnimation, loops: Bool = false, isStill: Bool = false) {
        self.animation = animation
        self.loops = loops
        self.isStill = isStill
    }

    public var body: some View {
        PaletteAnimationView(animation.rawValue, loops: loops, isStill: isStill) { [animation] in
            TablyResourceAnimation.json(named: animation.rawValue)
        }
    }
}
