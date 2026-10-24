import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct GuidesHubScreen: View {
    @Environment(GuideProgress.self) private var progress: GuideProgress?
    @Environment(\.featureFlags) private var flags

    public init() {}

    public var body: some View {
        let overview =
            progress?.overview(flags: flags)
            ?? GuideOverview(
                guides: Guide.allCases.filter { $0.isAvailable(flags: flags) }, done: [])
        ScrollView {
            LazyVStack(spacing: .spaceXL) {
                GuidesProgressCard(overview: overview)
                GuidesNextCard(overview: overview)
                ForEach(overview.categories) { GuidesCategory(category: $0, overview: overview) }
            }
            .padding(.horizontal, .spaceInset)
            .padding(.vertical, .spaceL)
        }
        .readableWidth()
        .background(.groupedBackground)
        .fontDesign(.rounded)
        .navigationTitle("Guides")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct GuidesProgressCard: View {
    @Environment(\.appTint) private var appTint
    let overview: GuideOverview

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Text(verbatim: overview.progressTitle).font(.rowTitle)
            ProgressView(value: overview.fraction)
                .tint(appTint)
                .accessibilityHidden(true)
            Text(verbatim: overview.remainingText).font(.rowDetail).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.spaceL)
        .background(.groupedRow, in: .rect(cornerRadius: .radiusM))
        .accessibilityElement(children: .combine)
    }
}

private struct GuidesNextCard: View {
    @Environment(\.showGuide) private var showGuide
    let overview: GuideOverview

    var body: some View {
        VStack(spacing: .spaceM) {
            if let next = overview.next {
                TablyAnimationView(next.animation)
                    .frame(maxWidth: .emptyAnimationWidth)
                VStack(spacing: .spaceXS) {
                    Text(verbatim: overview.nextTitle)
                        .font(.chipLabel)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(verbatim: next.title).font(.titleMedium)
                    Text(verbatim: next.subtitle).font(.rowDetail).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                Button(overview.startTitle(next)) { showGuide?(next) }
                    .primaryButton()
                    .accessibilityLabel(overview.startAccessibilityLabel(next))
                    .accessibilityValue(Text("\(next.minutes) min"))
            } else {
                TablyAnimationView(.done, isStill: true)
                    .frame(maxWidth: .emptyAnimationWidth)
                VStack(spacing: .spaceXS) {
                    Text(verbatim: overview.completeTitle).font(.titleMedium)
                    Text(verbatim: overview.remainingText)
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.spaceL)
        .background(.groupedRow, in: .rect(cornerRadius: .radiusM))
    }
}

private struct GuidesCategory: View {
    let category: GuideCategory
    let overview: GuideOverview

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            AdaptiveStack(spacing: .spaceXS) {
                Text(verbatim: category.title)
                    .font(.rowTitle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: overview.countText(in: category))
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .accessibilityLabel(overview.countAccessibilityLabel(in: category))
            }
            .padding(.horizontal, .spaceS)
            ForEach(overview.guides(in: category)) {
                GuideCard(guide: $0, isDone: overview.isDone($0))
            }
        }
    }
}

private struct GuideCard: View {
    @Environment(\.showGuide) private var showGuide
    @Environment(\.appTint) private var appTint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let guide: Guide
    let isDone: Bool

    var body: some View {
        Button {
            showGuide?(guide)
        } label: {
            HStack(spacing: .spaceM) {
                if !dynamicTypeSize.isAccessibilitySize {
                    TablyAnimationView(guide.animation, isStill: true)
                        .frame(width: 96)
                        .padding(.spaceXS)
                        .background(
                            appTint.opacity(.opacityFill), in: .rect(cornerRadius: .radiusS)
                        )
                        .allowsHitTesting(false)
                }
                VStack(alignment: .leading, spacing: .space2XS) {
                    Text(verbatim: guide.title).font(.rowTitle)
                    Text(verbatim: guide.subtitle).font(.rowDetail).foregroundStyle(.secondary)
                    Label("\(guide.minutes) min", systemImage: "clock")
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: .spaceS)
                if isDone {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.amountRow)
                        .foregroundStyle(Color.retroOlive)
                        .accessibilityLabel(Text("Done"))
                } else {
                    Image(systemName: "chevron.forward")
                        .font(.rowDetail.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.spaceM)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(.groupedRow, in: .rect(cornerRadius: .radiusM))
        .accessibilityElement(children: .combine)
    }
}
