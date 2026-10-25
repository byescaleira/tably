import FeatureCore
import FeatureFeed
import FeatureSources
import FeatureStore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct FeedHost: View {
    @Environment(SessionModel.self) private var session
    @Environment(LibraryState.self) private var library
    @Environment(SourceLibrary.self) private var sources
    @Environment(\.featureFlags) private var flags
    @Environment(StoreModel.self) private var store

    var body: some View {
        ModelHost(FeedModel(repositories: session.repositories, library: library)) {
            ModelHost(
                SourcesModel(
                    library: sources, filters: library,
                    isPro: { [store, flags] in ProGate.isPro(store: store, flags: flags) })
            ) {
                FeedSwitch()
            }
        }
    }
}

private struct FeedSwitch: View {
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Group {
            switch navigation.feedKind {
            case .tabNews: FeedScreen()
            case .sources: SourcesScreen()
            }
        }
        .navigationTitle(navigation.feedKind.title)
        #if os(tvOS)
            .safeAreaBar(edge: .top, spacing: 0) {
                FeedKindMenu()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, .spaceInset)
                .padding(.vertical, .spaceS)
            }
        #else
            .toolbarTitleMenu { FeedKindPicker() }
        #endif
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .sensoryFeedback(.selection, trigger: navigation.feedKind)
    }
}

private struct FeedKindPicker: View {
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        Picker(selection: $navigation.feedKind) {
            ForEach(FeedKind.allCases) { kind in
                Label(kind.title, systemImage: kind.symbol).tag(kind)
            }
        } label: {
            Text("Feed")
        }
        .pickerStyle(.inline)
    }
}

#if os(tvOS)
    private struct FeedKindMenu: View {
        @Environment(TablyNavigation.self) private var navigation

        var body: some View {
            Menu {
                FeedKindPicker()
            } label: {
                Label(navigation.feedKind.title, systemImage: "chevron.down")
            }
        }
    }
#endif
