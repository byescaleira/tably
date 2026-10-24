import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct ArticleScreen: View {
    @Environment(ArticleModel.self) private var model

    public init() {}

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: .spaceXL) {
                ArticleHeader()
                Divider()
                if let document = model.document {
                    MarkdownView(document)
                } else {
                    ArticleSummary()
                }
                ArticleWebsite()
            }
            .padding(.horizontal, .spaceInset)
            .padding(.vertical, .spaceL)
        }
        .readableWidth()
        .background(.groupedBackground)
        .fontDesign(.rounded)
        .navigationTitle(model.sourceTitle)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        #if !os(tvOS)
            .toolbar {
                if let link = model.link {
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(item: link, subject: Text(model.title)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        .tint(Color.primary)
                    }
                }
            }
        #endif
    }
}

private struct ArticleHeader: View {
    @Environment(ArticleModel.self) private var model
    @Environment(\.appTint) private var appTint

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Label(model.sourceTitle, systemImage: "dot.radiowaves.up.forward")
                .font(.rowDetail.weight(.semibold))
                .foregroundStyle(appTint)
            Text(model.title)
                .font(.titleLarge)
                .accessibilityAddTraits(.isHeader)
            if !model.byline.isEmpty {
                Text(model.byline).font(.rowDetail).foregroundStyle(.secondary)
            }
        }
    }
}

private struct ArticleSummary: View {
    @Environment(ArticleModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceM) {
            if !model.summary.isEmpty {
                Text(model.summary).font(.body)
            }
            Text(model.summaryNote).font(.rowDetail).foregroundStyle(.secondary)
        }
    }
}

private struct ArticleWebsite: View {
    @Environment(ArticleModel.self) private var model

    var body: some View {
        if let link = model.link {
            #if os(tvOS)
                if let host = model.linkText {
                    Text(verbatim: host).font(.rowDetail).foregroundStyle(.secondary)
                }
            #else
                Link(destination: link) {
                    Label(model.openTitle, systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .primaryButton()
            #endif
        }
    }
}
