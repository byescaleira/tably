import SwiftUI
import TablyDesignSystem

public struct PublicationRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.appTint) private var appTint
    let summary: PublicationSummary

    public init(summary: PublicationSummary) {
        self.summary = summary
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            HStack(spacing: .spaceXS) {
                if summary.showsAuthor {
                    Image(systemName: summary.authorSymbol)
                        .font(.rowDetail)
                        .imageScale(.large)
                        .foregroundStyle(appTint)
                }
                Text(summary.byline)
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                Spacer(minLength: .spaceXS)
                if summary.isSponsored {
                    Chip("Sponsored", color: .secondary)
                }
            }
            Text(summary.title)
                .font(.rowTitle)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            if let domain = summary.domain {
                RowMetric(domain, symbol: "link").lineLimit(1)
            }
            HStack(spacing: .spaceM) {
                RowMetric(summary.tabcoinsText, symbol: "arrowtriangle.up")
                RowMetric(summary.commentsText, symbol: "bubble.left")
            }
            .monospacedDigit()
            if let progress = summary.progress {
                ProgressView(value: progress)
                    .tint(appTint)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, .spaceXS)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary.accessibilityLabel)
    }
}

private struct RowMetric: View {
    let text: String
    let symbol: String

    init(_ text: String, symbol: String) {
        self.text = text
        self.symbol = symbol
    }

    var body: some View {
        HStack(spacing: .space2XS) {
            Image(systemName: symbol).imageScale(.small)
            Text(verbatim: text)
        }
        .font(.rowDetail)
        .foregroundStyle(.secondary)
    }
}
