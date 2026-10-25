import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct SourcesScreen: View {
    @Environment(SourcesModel.self) private var sources
    @Environment(\.scenePhase) private var scenePhase

    public init() {}

    public var body: some View {
        @Bindable var sources = sources
        Group {
            if sources.showsEmptyState {
                SourcesEmptyState()
            } else if let failure = sources.failure {
                FailureStateView(
                    failure, title: sources.failureTitle, message: sources.failureMessage,
                    actionTitle: sources.retryTitle
                ) {
                    Task { await sources.refresh() }
                }
            } else {
                List {
                    SourcesArticlesSection()
                }
                .listStyle(.plain)
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .refreshable { await sources.refresh() }
        .refreshCommand { await sources.refresh() }
        .task { await sources.start() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await sources.start() }
        }
        #if !os(tvOS)
            .toolbar { SourcesToolbar() }
            .sheet(isPresented: $sources.isAdding) {
                ModelHost(AddSourceModel(library: sources.library, isPro: { sources.isProOn })) {
                    AddSourceScreen()
                }
            }
        #endif
    }
}

private struct SourcesArticlesSection: View {
    @Environment(SourcesModel.self) private var sources

    var body: some View {
        Section {
            if sources.isLoading {
                ForEach(sources.examples, id: \.self) { summary in
                    SourceArticleRow(summary: summary)
                        .loading(true)
                        .accessibilityHidden(summary != sources.examples.first)
                        .accessibilityLabel(Text("Loading articles"))
                }
            } else {
                ForEach(sources.articles, id: \.key) { article in
                    SourceArticleLink(article: article, now: sources.now)
                }
            }
        }
    }
}

#if !os(tvOS)
    private struct SourcesToolbar: ToolbarContent {
        @Environment(SourcesModel.self) private var sources
        @Environment(\.open) private var open
        @Environment(\.navigationSection) private var section
        @Environment(\.pro) private var pro

        var body: some ToolbarContent {
            if sources.showsManage {
                ToolbarItem(placement: .primaryAction) {
                    Button(sources.manageTitle, systemImage: "list.bullet") {
                        open(.sources, in: section)
                    }
                    .tint(Color.primary)
                }
                FixedToolbarSpacer(placement: .primaryAction)
            }
            ToolbarItem(placement: .primaryAction) {
                Button(sources.addTitle, systemImage: "plus") {
                    if sources.canAdd { sources.add() } else { pro.present() }
                }
                .accessibilityValue(sources.canAdd ? "" : pro.requirement)
                .tint(Color.primary)
            }
        }
    }
#endif

private struct SourcesEmptyState: View {
    @Environment(SourcesModel.self) private var sources

    var body: some View {
        EmptyStateView(
            title: sources.emptyTitle, description: sources.emptyDescription,
            actionTitle: Self.canAdd ? sources.addTitle : nil,
            action: Self.canAdd ? { sources.add() } : nil
        ) {
            VStack(alignment: .leading, spacing: .spaceM) {
                ForEach(sources.examples, id: \.self) { SourceArticleRow(summary: $0) }
            }
            .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.groupedBackground)
    }

    private static var canAdd: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }
}
