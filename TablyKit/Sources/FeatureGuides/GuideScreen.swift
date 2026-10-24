import FeatureCore
import SwiftUI

public struct GuideScreen: View {
    @Environment(GuideProgress.self) private var progress: GuideProgress?
    private let guide: Guide

    public init(_ guide: Guide) {
        self.guide = guide
    }

    public var body: some View {
        TutorialScreen(pages: guide.pages) { progress?.complete(guide) }
    }
}
