import FeatureCore
import SwiftUI

struct TutorialPage: Identifiable {
    let id = UUID()
    let animation: TablyAnimation
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var steps: [GuideStep] = []
}

extension Guide {
    var pages: [TutorialPage] {
        switch self {
        case .tour: Self.tourPages
        case .tabcoins: Self.tabcoinsPages
        case .library: Self.libraryPages
        case .translate: Self.translatePages
        case .listen: Self.listenPages
        case .participate: Self.participatePages
        case .publish: Self.publishPages
        case .safety: Self.safetyPages
        case .appearance: Self.appearancePages
        case .privacy: Self.privacyPages
        }
    }
}
