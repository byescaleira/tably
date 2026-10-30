import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct SectionStack: View {
    @Environment(TablyNavigation.self) private var navigation
    let section: AppSection

    var body: some View {
        SectionModels(section: section) {
            switch navigation.layout {
            case .folded where navigation.splitsReading(section):
                SectionFold(section: section)
            case .columns where navigation.splitsReading(section):
                SectionSplit(section: section)
            default:
                SectionPath(section: section)
            }
        }
        .environment(\.navigationSection, section)
        .environment(\.opensRoutes, true)
    }
}

private struct SectionPath: View {
    @Environment(TablyNavigation.self) private var navigation
    let section: AppSection

    var body: some View {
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

private struct SectionFold: View {
    @Environment(TablyNavigation.self) private var navigation
    @State private var page: PanePage?
    let section: AppSection

    var body: some View {
        FoldAwareArrangement(.split) {
            if navigation.layout.readingComesFirst { reading } else { list }
        } secondary: {
            if navigation.layout.readingComesFirst { list } else { reading }
        }
        .onChange(of: page?.id) {
            AccessibilityNotification.ScreenChanged(nil).post()
        }
        .onChange(of: navigation.reading[section]?.id) { _, opened in
            if opened != nil { page = nil }
        }
    }

    private var list: some View {
        SectionPath(section: section)
            .environment(\.readingRoute, navigation.reading[section]?.route)
            .environment(\.paneDestination, paneDestination)
    }

    @ViewBuilder private var reading: some View {
        if let page {
            NavigationStack {
                page.view
                    .id(page.id)
                    .toolbar { ReadingCloseItem { self.page = nil } }
            }
        } else {
            ReadingColumn(section: section)
        }
    }

    private var paneDestination: PaneDestinationAction? {
        guard section == .settings else { return nil }
        return PaneDestinationAction(selectedID: page?.rowID) { view, rowID in
            navigation.closeReading(in: section)
            page = PanePage(rowID: rowID, view: view)
        }
    }
}

private struct PanePage {
    let id = UUID()
    let rowID: String?
    let view: AnyView
}

private struct ReadingCloseItem: ToolbarContent {
    let close: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button("Close", systemImage: "xmark", action: close)
                #if !os(tvOS)
                    .keyboardShortcut(.cancelAction)
                #endif
        }
        FixedToolbarSpacer(placement: .primaryAction)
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
                            ReadingCloseItem { navigation.closeReading(in: section) }
                        }
                } else {
                    ReadingPlaceholder(section: section)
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
    let section: AppSection

    var body: some View {
        AnimatedEmptyStateView(
            section.readingPlaceholderAnimation, title: section.readingPlaceholderTitle,
            description: section.readingPlaceholderMessage
        ) {
            EmptyView()
        }
    }
}
