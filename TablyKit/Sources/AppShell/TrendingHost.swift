import FeatureCore
import FeatureSearch
import SwiftUI

struct TrendingHost: View {
    @Environment(TrendingState.self) private var trending

    var body: some View {
        ModelHost(TrendingModel(state: trending)) {
            TrendingScreen()
        }
    }
}
