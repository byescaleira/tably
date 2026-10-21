import SwiftUI
import TablyDesignSystem
import TablyMarkdown

struct MarkdownDetails: View {
    @Environment(\.markdownFootnotes) private var footnotes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded = false
    let summary: [MarkdownInline]
    let blocks: [MarkdownBlock]

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceM) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) { isExpanded.toggle() }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: .spaceS) {
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                    title
                        .font(.rowTitle)
                        .fontDesign(nil)
                        .foregroundStyle(Color.primary)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, minHeight: .rowHeight, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))
            if isExpanded {
                VStack(alignment: .leading, spacing: .spaceL) {
                    MarkdownBlocks(blocks: blocks)
                }
                .transition(.opacity)
            }
        }
        .padding(.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentSurface(in: .rect(cornerRadius: .radiusM))
    }

    private var title: Text {
        summary.isEmpty
            ? Text("Details")
            : Text(MarkdownText.attributed(summary, bold: true, footnotes: footnotes))
    }
}
