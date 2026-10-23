import FeatureCore
import SwiftUI
import TablyDesignSystem

struct SummaryControl: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var showsAction = true

    var body: some View {
        if content.canSummarize {
            switch content.summaryState {
            case .idle where showsAction:
                Button {
                    Task { await content.summarize() }
                } label: {
                    TextActionLabel(text: content.summarizeTitle, systemImage: "text.append")
                }
                .buttonStyle(.plain)
                .foregroundStyle(appTint)
            case .working where showsAction:
                TextActionLabel(text: content.summarizingLabel, systemImage: "text.append")
                    .symbolEffect(.pulse, isActive: !reduceMotion)
                    .foregroundStyle(.secondary)
            case .done:
                SummaryCard()
            case .idle, .working:
                EmptyView()
            case .failed:
                VStack(alignment: .leading, spacing: .space2XS) {
                    Text(content.summaryFailure).font(.rowDetail).foregroundStyle(.secondary)
                    RetryButton { Task { await content.summarize() } }
                }
            }
        }
    }
}

private struct SummaryCard: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Label(content.summaryTitle, systemImage: "text.append")
                .font(.rowTitle)
            ForEach(Array(content.summaryPoints.enumerated()), id: \.offset) { _, point in
                HStack(alignment: .firstTextBaseline, spacing: .spaceS) {
                    Image(systemName: "circle.fill")
                        .font(.icon(.xs))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(point)
                }
            }
            Text(content.summaryFooter).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.spaceInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface(in: .rect(cornerRadius: .radiusM))
        .accessibilityElement(children: .combine)
    }
}
