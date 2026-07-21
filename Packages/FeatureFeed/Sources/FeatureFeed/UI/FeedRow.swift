import SwiftUI
import Cosmos
import TablyDomain

/// A single feed row built from Cosmos atoms: a ``CosmosCard`` whose header is
/// the post title (``CosmosText`` at `.headline`) and whose body is a metadata
/// row (owner + tabcoins + comment count) of ``CosmosLabel``/``CosmosText`` at
/// `.caption` in the theme's secondary color. All chrome (surface, border,
/// radius, shadow, typography) flows from ``CosmosTheme``/``CosmosConfiguration``
/// injected at the app root — this view names no color, font, or metric inline.
public struct FeedRow: View {
    public let item: FeedItem

    @Environment(\.cosmosTheme) private var theme

    public init(item: FeedItem) { self.item = item }

    public var body: some View {
        CosmosCard {
            CosmosText(verbatim: item.title)
                .cosmosTextStyle(.headline)
                .lineLimit(2)
        } body: {
            HStack(spacing: 12) {
                CosmosText(verbatim: "@\(item.ownerUsername)")
                    .cosmosTextStyle(.caption)
                    .foregroundStyle(theme.colors.secondary)
                Spacer()
                CosmosLabel(verbatim: "\(item.tabcoins)", systemImage: "arrow.up")
                    .cosmosTextStyle(.caption)
                    .foregroundStyle(theme.colors.secondary)
                CosmosLabel(verbatim: "\(item.commentCount)", systemImage: "bubble.right")
                    .cosmosTextStyle(.caption)
                    .foregroundStyle(theme.colors.secondary)
            }
        }
    }
}