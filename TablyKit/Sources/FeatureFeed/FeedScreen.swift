import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct FeedScreen: View {
    @Environment(FeedModel.self) private var feed
    @Environment(SessionModel.self) private var session
    @Environment(\.scenePhase) private var scenePhase

    public init() {}

    public var body: some View {
        Group {
            if feed.showsEmptyState {
                FeedEmptyState()
            } else {
                List {
                    #if os(tvOS)
                        FeedOrderSection()
                    #endif
                    FeedPublicationsSection()
                    FeedFooterSection()
                }
                .listStyle(.plain)
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .refreshable { await feed.load() }
        .refreshCommand { await feed.load() }
        .task(id: FeedLoadKey(order: feed.order, generation: session.generation)) {
            await feed.start(generation: session.generation)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await feed.refreshIfStale() }
        }
        #if !os(tvOS)
            .toolbar {
                FeedOrderMenu()
                FixedToolbarSpacer(placement: .primaryAction)
                WriteMenu()
            }
        #endif
    }
}

#if !os(tvOS)
    private struct FeedOrderMenu: ToolbarContent {
        @Environment(FeedModel.self) private var feed

        var body: some ToolbarContent {
            @Bindable var feed = feed
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(selection: $feed.order) {
                        ForEach(FeedModel.orders, id: \.self) { order in
                            Label(
                                FeedModel.title(of: order), systemImage: FeedModel.symbol(of: order)
                            )
                            .tag(order)
                        }
                    } label: {
                        Text("Order")
                    }
                } label: {
                    Label(
                        FeedModel.title(of: feed.order),
                        systemImage: FeedModel.symbol(of: feed.order))
                }
                .tint(Color.primary)
                .sensoryFeedback(.selection, trigger: feed.order)
            }
        }
    }
#endif

private struct FeedLoadKey: Hashable {
    let order: FeedQuery.Order
    let generation: Int
}

#if os(tvOS)
    private struct FeedOrderPicker: View {
        @Environment(FeedModel.self) private var feed

        var body: some View {
            @Bindable var feed = feed
            HStack(spacing: .spaceL) {
                Picker("Order", selection: $feed.order) {
                    ForEach(FeedModel.orders, id: \.self) { order in
                        Text(FeedModel.title(of: order)).tag(order)
                    }
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                .labelsHidden()
                .fixedSize()
                .sensoryFeedback(.selection, trigger: feed.order)
                Spacer(minLength: .spaceL)
                Button("Refresh", systemImage: "arrow.clockwise") {
                    Task { await feed.load() }
                }
                .disabled(feed.isLoading)
            }
        }
    }
#endif

#if os(tvOS)
    private struct FeedOrderSection: View {
        var body: some View {
            Section {
            } header: {
                FeedOrderPicker().textCase(nil)
            }
        }
    }
#endif

private struct FeedPublicationsSection: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        Section {
            if feed.isLoading {
                ForEach(FeedModel.placeholders) { publication in
                    PublicationRow(summary: feed.summary(of: publication))
                        .loading(true)
                        .accessibilityHidden(publication.id != FeedModel.placeholders.first?.id)
                        .accessibilityLabel(Text("Loading posts"))
                }
            } else {
                ForEach(feed.shownPublications) { publication in
                    PublicationLink(
                        publication: publication, summary: feed.summary(of: publication)
                    )
                    .task { await feed.loadMoreIfNeeded(after: publication) }
                }
            }
        } header: {
            if let offline = feed.offlineText {
                Chip(offline, color: .secondary).textCase(nil)
            }
        }
    }
}

private struct FeedFooterSection: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        if feed.isLoadingMore {
            Section {
                ProgressView().frame(maxWidth: .infinity)
            }
        } else if feed.footerError != nil {
            Section {
                FailureRow(message: feed.footerErrorDescription) { await feed.retry() }
            }
        } else if feed.suggestsRecent {
            Section {
                Button("See Recent", systemImage: "clock") { feed.showRecent() }
            } footer: {
                Text("You've seen every relevant post from the last days.")
            }
        }
        if let muted = feed.mutedText {
            Section {
            } footer: {
                Label(muted, systemImage: "line.3.horizontal.decrease.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct FeedEmptyState: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        VStack(spacing: .spaceL) {
            #if os(tvOS)
                FeedOrderPicker()
                    .padding(.horizontal, .spaceInset)
                    .padding(.top, .spaceS)
            #endif
            if let failure = feed.failure {
                FailureStateView(
                    failure, title: feed.emptyStateTitle, message: feed.emptyStateDescription,
                    actionTitle: feed.emptyStateActionTitle
                ) {
                    Task { await feed.emptyStateAction() }
                }
            } else {
                EmptyStateView(
                    title: feed.emptyStateTitle, description: feed.emptyStateDescription,
                    actionTitle: feed.emptyStateActionTitle,
                    action: { Task { await feed.emptyStateAction() } }
                ) {
                    ForEach(feed.examples, id: \.self) { summary in
                        PublicationRow(summary: summary)
                    }
                }
            }
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.groupedBackground)
    }
}
