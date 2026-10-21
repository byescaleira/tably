import SwiftUI
import TablyDesignSystem
import TablyMarkdown

extension EnvironmentValues {
    @Entry var markdownFootnotes: [String: Int] = [:]
}

public struct MarkdownView: View {
    @Environment(\.appTint) private var appTint
    private let document: MarkdownDocument

    public init(_ document: MarkdownDocument) {
        self.document = document
    }

    public var body: some View {
        LazyVStack(alignment: .leading, spacing: .spaceL) {
            ForEach(Array(document.blocks.enumerated()), id: \.offset) { _, block in
                MarkdownBlockView(block: block).markdownFocusable(block.receivesFocus)
            }
            if !document.footnotes.isEmpty {
                MarkdownFootnotes(footnotes: document.footnotes).markdownFocusable(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tint(appTint)
        .environment(\.markdownFootnotes, document.footnoteNumbers)
    }
}

struct MarkdownBlocks: View {
    let blocks: [MarkdownBlock]

    var body: some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            MarkdownBlockView(block: block)
        }
    }
}

private struct MarkdownFootnotes: View {
    @Environment(\.markdownFootnotes) private var numbers
    let footnotes: [MarkdownFootnote]

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceM) {
            Divider()
            Text("Notes").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(footnotes, id: \.label) { note in
                HStack(alignment: .firstTextBaseline, spacing: .spaceS) {
                    Text(verbatim: "\(numbers[note.label] ?? 0).")
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: .spaceS) {
                        MarkdownBlocks(blocks: note.blocks)
                    }
                }
            }
        }
    }
}
