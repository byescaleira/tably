import FeatureCore
import SwiftUI
import TablyDesignSystem

struct PaywallComparison: View {
    @Environment(\.featureFlags) private var flags
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var scaledColumn: CGFloat = .paywallColumn

    private var column: CGFloat { min(scaledColumn, .paywallColumn * 1.5) }

    var body: some View {
        VStack(spacing: .spaceM) {
            VStack(spacing: 0) {
                if !dynamicTypeSize.isAccessibilitySize { header }
                ForEach(PaywallFeature.shown(listens: flags?.isOn(.voices) == true)) { feature in
                    Divider()
                    if dynamicTypeSize.isAccessibilitySize {
                        stackedRow(feature)
                    } else {
                        row(feature)
                    }
                }
            }
            .padding(.horizontal, .spaceM)
            .padding(.vertical, .spaceS)
            .background(alignment: .trailing) {
                if !dynamicTypeSize.isAccessibilitySize { proColumn }
            }
            .background(.sheetCard, in: .rect(cornerRadius: .radiusL))
            Text(
                "Reading, voting, commenting and publishing are free forever. Tably Pro adds saved posts offline, iCloud, filters and themes."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }

    private var header: some View {
        HStack(spacing: .spaceS) {
            Spacer(minLength: 0)
            Text("Free")
                .font(.chipLabel)
                .foregroundStyle(.secondary)
                .frame(width: column)
            Text(verbatim: "Pro")
                .font(.chipLabel)
                .foregroundStyle(.primary)
                .frame(width: column)
        }
        .textCase(.uppercase)
        .padding(.vertical, .spaceS)
        .accessibilityHidden(true)
    }

    private var proColumn: some View {
        RoundedRectangle(cornerRadius: .radiusM)
            .fill(Color.retroMustard.opacity(.opacityFill))
            .frame(width: column + .spaceS)
            .padding(.trailing, .spaceS)
            .padding(.vertical, .spaceS)
    }

    private func stackedRow(_ feature: PaywallFeature) -> some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Text(feature.title).font(.subheadline.weight(.semibold))
            HStack(spacing: .spaceS) {
                Text("Free").font(.chipLabel).foregroundStyle(.secondary)
                PaywallCell(value: feature.free)
            }
            HStack(spacing: .spaceS) {
                Text(verbatim: "Pro").font(.chipLabel)
                PaywallCell(value: feature.pro)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, .spaceM)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(feature.accessibilityLabel)
    }

    private func row(_ feature: PaywallFeature) -> some View {
        HStack(spacing: .spaceS) {
            Text(feature.title)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
            PaywallCell(value: feature.free).frame(width: column)
            PaywallCell(value: feature.pro).frame(width: column)
        }
        .padding(.vertical, .spaceM)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(feature.accessibilityLabel)
    }
}

private struct PaywallCell: View {
    let value: PaywallFeature.Value

    var body: some View {
        switch value {
        case .yes:
            Image(systemName: "checkmark.circle.fill")
                .font(.icon(.m, weight: .semibold))
                .foregroundStyle(Color.retroOlive)
        case .no:
            Image(systemName: "minus")
                .font(.icon(.s, weight: .semibold))
                .foregroundStyle(.tertiary)
        case .text(let text):
            Text(text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
        }
    }
}

enum PaywallFeature: CaseIterable, Identifiable {
    case participate, safety, trending, sources, saved, sync, filters, themes, listen

    enum Value: Equatable {
        case yes, no
        case text(String)
    }

    var id: Self { self }

    static func shown(listens: Bool) -> [PaywallFeature] {
        allCases.filter { $0 != .listen || listens }
    }

    var title: String {
        switch self {
        case .participate: String(appLocalized: "Read, vote, comment and publish")
        case .safety: String(appLocalized: "Hide, block and translate")
        case .trending: String(appLocalized: "Trending topics")
        case .sources: String(appLocalized: "RSS sources")
        case .saved: String(appLocalized: "Saved posts to read offline")
        case .sync: String(appLocalized: "Library in iCloud")
        case .filters: String(appLocalized: "Mute words and topics")
        case .themes: String(appLocalized: "Exclusive icons and reading themes")
        case .listen: String(appLocalized: "Listen to posts")
        }
    }

    var free: Value {
        switch self {
        case .participate, .safety, .trending: .yes
        case .sources: .text(String(appLocalized: "Up to \(SourceLibrary.freeLimit)"))
        case .sync: .text(String(appLocalized: "This device"))
        case .saved, .filters, .themes, .listen: .no
        }
    }

    var pro: Value {
        switch self {
        case .sources: .text(String(appLocalized: "Unlimited"))
        default: .yes
        }
    }

    var accessibilityLabel: String {
        String(appLocalized: "\(title): Free, \(Self.spoken(free)); Pro, \(Self.spoken(pro))")
    }

    private static func spoken(_ value: Value) -> String {
        switch value {
        case .yes: String(appLocalized: "included")
        case .no: String(appLocalized: "not included")
        case .text(let text): text
        }
    }
}
