import FeatureCore
import SwiftUI
import TablyDesignSystem

struct PublicationRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let summary: PublicationSummary

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            if summary.isSponsored {
                Chip("Sponsored", color: .secondary)
            }
            Text(summary.title)
                .font(.rowTitle)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            if let domain = summary.domain {
                HStack(spacing: .spaceXS) {
                    Image(systemName: "link").imageScale(.small)
                    Text(domain).lineLimit(1)
                }
                .font(.rowDetail)
                .foregroundStyle(.secondary)
            }
            Text(summary.details)
                .font(.rowDetail)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, .space2XS)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary.accessibilityLabel)
    }
}
