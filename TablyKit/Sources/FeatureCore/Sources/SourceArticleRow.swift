import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct SourceArticleSummary: Hashable, Sendable {
    public let title: String
    public let byline: String
    public let summary: String
    public let accessibilityLabel: String

    public init(_ article: SourceArticle, now: Date) {
        title = article.title
        let age = PublicationSummary.age(of: article.publishedAt, now: now)
        byline = [article.sourceTitle, age].compactMap(\.self).joined(separator: " · ")
        summary = article.summary
        accessibilityLabel = [article.title, byline].joined(separator: ", ")
    }
}

public struct SourceArticleRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.appTint) private var appTint
    let summary: SourceArticleSummary

    public init(summary: SourceArticleSummary) {
        self.summary = summary
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            HStack(alignment: .firstTextBaseline, spacing: .spaceXS) {
                Image(systemName: "dot.radiowaves.up.forward")
                    .font(.rowDetail)
                    .foregroundStyle(appTint)
                Text(summary.byline)
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            }
            Text(summary.title)
                .font(.rowTitle)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            if !summary.summary.isEmpty {
                Text(summary.summary)
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
            }
        }
        .padding(.vertical, .spaceXS)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary.accessibilityLabel)
    }
}

public struct SourceArticleLink: View {
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    @Environment(\.readingRoute) private var readingRoute
    @Environment(\.appTint) private var appTint
    let article: SourceArticle
    let summary: SourceArticleSummary

    public init(article: SourceArticle, now: Date) {
        self.article = article
        summary = SourceArticleSummary(article, now: now)
    }

    public var body: some View {
        let isReading = readingRoute == .article(article)
        Button {
            open(.article(article), in: section)
        } label: {
            SourceArticleRow(summary: summary)
        }
        .buttonStyle(.plain)
        .modifier(SelectedRow(isOn: isReading, tint: appTint))
        .accessibilityAddTraits(isReading ? .isSelected : [])
    }
}
