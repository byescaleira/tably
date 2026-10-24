import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct SectionStack: View {
    @Environment(TablyNavigation.self) private var navigation
    let section: AppSection

    var body: some View {
        Group {
            if navigation.splitsReading(section) {
                SectionSplit(section: section)
            } else {
                NavigationStack(path: navigation.path(for: section)) {
                    SectionScreen(section: section)
                        .navigationDestination(for: Route.self) { route in
                            RouteScreen(route: route)
                                .environment(
                                    \.close,
                                    CloseAction { navigation.close(in: section, reading: false) })
                        }
                }
            }
        }
        .environment(\.navigationSection, section)
        .environment(\.opensRoutes, true)
    }
}

private struct SectionSplit: View {
    @Environment(TablyNavigation.self) private var navigation
    let section: AppSection

    var body: some View {
        NavigationSplitView {
            SectionScreen(section: section)
                .environment(\.readingRoute, navigation.reading[section]?.route)
                .navigationSplitViewColumnWidth(
                    min: .inspectorMin, ideal: .listColumn, max: .inspectorMax)
        } detail: {
            ReadingColumn(section: section)
        }
        .navigationSplitViewStyle(.balanced)
    }
}

private struct ReadingColumn: View {
    @Environment(TablyNavigation.self) private var navigation
    let section: AppSection

    var body: some View {
        NavigationStack(path: navigation.readingPath(for: section)) {
            Group {
                if let reading = navigation.reading[section] {
                    RouteScreen(route: reading.route)
                        .id(reading.id)
                        .toolbar {
                            ToolbarItem(placement: .primaryAction) {
                                Button("Close", systemImage: "xmark") {
                                    navigation.closeReading(in: section)
                                }
                                #if !os(tvOS)
                                    .keyboardShortcut(.cancelAction)
                                #endif
                            }
                            FixedToolbarSpacer(placement: .primaryAction)
                        }
                } else {
                    ReadingPlaceholder()
                }
            }
            .navigationDestination(for: Route.self) { RouteScreen(route: $0) }
        }
        .onChange(of: navigation.reading[section]?.id) {
            AccessibilityNotification.ScreenChanged(nil).post()
        }
        .environment(
            \.open,
            TablyDestination { route, section in
                navigation.open(route, in: section, fromReading: true)
            }
        )
        .environment(\.close, CloseAction { navigation.close(in: section, reading: true) })
    }
}

private struct ReadingPlaceholder: View {
    var body: some View {
        AnimatedEmptyStateView(
            .posts, title: String(appLocalized: "Choose a Post"),
            description: String(appLocalized: "Posts you pick in the list open here.")
        ) {
            EmptyView()
        }
        .fontDesign(.rounded)
    }
}
