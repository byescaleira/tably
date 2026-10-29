import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct TopicScreen: View {
    @Environment(TopicModel.self) private var model

    public init() {}

    public var body: some View {
        Group {
            if model.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel(Text("Loading posts"))
            } else if model.items.isEmpty {
                AnimatedEmptyStateView(
                    .search, title: model.emptyTitle, description: model.emptyDescription
                ) {}
            } else {
                List {
                    Section {
                        ForEach(model.items) { item in
                            TopicItemRow(item: item)
                        }
                    } header: {
                        TopicHeader()
                    }
                }
                .listStyle(.plain)
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .task { await model.start() }
        .navigationTitle(model.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct TopicHeader: View {
    @Environment(TopicModel.self) private var model

    var body: some View {
        TopicLabel(title: model.header, symbol: model.symbol)
            .textCase(nil)
    }
}

private struct TopicItemRow: View {
    @Environment(TopicModel.self) private var model
    let item: TrendingItem

    var body: some View {
        switch item {
        case .publication(let publication):
            PublicationLink(publication: publication, summary: model.summary(of: publication))
        case .article(let article):
            SourceArticleLink(article: article, now: model.now)
        }
    }
}
