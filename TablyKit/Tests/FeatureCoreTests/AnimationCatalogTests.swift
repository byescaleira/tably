import TablyResource
import Testing

@testable import FeatureCore

struct AnimationCatalogTests {
    @Test(arguments: TablyAnimation.allCases)
    func everyAnimationIsEmbedded(animation: TablyAnimation) {
        #expect(TablyResourceAnimation.json(named: animation.rawValue) != nil)
    }

    @Test func everyGuideHasACategoryWithItself() {
        for guide in Guide.allCases {
            #expect(guide.category.guides.contains(guide))
        }
    }
}
