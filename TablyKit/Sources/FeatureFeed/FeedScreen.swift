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
                    FeedOrderSection()
                    FeedPublicationsSection()
                    FeedFooterSection()
                }
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .refreshable { await feed.load() }
        .task(id: FeedLoadKey(order: feed.order, generation: session.generation)) {
            await feed.load()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await feed.refreshIfStale() }
        }
        .navigationTitle("Home")
    }
}

private struct FeedLoadKey: Hashable {
    let order: FeedQuery.Order
    let generation: Int
}

private struct FeedOrderPicker: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        @Bindable var feed = feed
        Picker("Order", selection: $feed.order) {
            ForEach(FeedModel.orders, id: \.self) { order in
                Text(FeedModel.title(of: order)).tag(order)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .sensoryFeedback(.selection, trigger: feed.order)
    }
}

private struct FeedOrderSection: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        Section {
        } header: {
            VStack(alignment: .leading, spacing: .spaceM) {
                FeedOrderPicker()
                if let offline = feed.offlineText {
                    Chip(offline, color: .secondary)
                }
            }
            .textCase(nil)
        }
    }
}

private struct FeedPublicationsSection: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        Section {
            if feed.isLoading {
                ForEach(FeedModel.placeholders) { publication in
                    PublicationRow(summary: feed.summary(of: publication))
                        .redacted(reason: .placeholder)
                        .accessibilityHidden(publication.id != FeedModel.placeholders.first?.id)
                        .accessibilityLabel(Text("Loading posts"))
                }
            } else {
                ForEach(feed.publications) { publication in
                    FeedPublicationLink(publication: publication)
                        .task { await feed.loadMoreIfNeeded(after: publication) }
                }
            }
        }
    }
}

private struct FeedPublicationLink: View {
    @Environment(FeedModel.self) private var feed
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    let publication: Publication

    var body: some View {
        Button {
            open(.publication(publication.reference), in: section)
        } label: {
            PublicationRow(summary: feed.summary(of: publication))
        }
        .buttonStyle(.plain)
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
                Button("Try Again", systemImage: "arrow.clockwise") {
                    Task { await feed.retry() }
                }
            } footer: {
                Text(feed.footerErrorDescription)
            }
        } else if feed.suggestsRecent {
            Section {
                Button("See Recent", systemImage: "clock") { feed.showRecent() }
            } footer: {
                Text("You've seen every relevant post from the last days.")
            }
        }
    }
}

private struct FeedEmptyState: View {
    @Environment(FeedModel.self) private var feed

    var body: some View {
        VStack(spacing: .spaceL) {
            FeedOrderPicker()
                .padding(.horizontal, .spaceInset)
                .padding(.top, .spaceS)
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
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.groupedBackground)
    }
}
