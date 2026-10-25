import FeatureCore
import FeatureSearch
import SwiftUI

struct TrendingHost: View {
    @Environment(TrendingState.self) private var trending
    @Environment(LibraryState.self) private var library

    var body: some View {
        ModelHost(TrendingModel(state: trending, filters: library)) {
            TrendingScreen()
        }
    }
}
