import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct SearchScreen: View {
    public init() {}

    public var body: some View {
        AnimatedEmptyStateView(
            .search, title: String(appLocalized: "Search Is Coming"),
            description: String(
                appLocalized:
                    "Soon you'll find TabNews posts and people here. Until then, browse the Feed or look in your Library."
            )
        ) {}
        .fontDesign(.rounded)
        .navigationTitle(AppSection.search.title)
    }
}
