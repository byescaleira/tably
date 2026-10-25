import SwiftUI
import TablyDesignSystem
import TablyMarkdown

struct MarkdownBlockView: View {
    let block: MarkdownBlock

    var body: some View {
        switch block {
        case .heading(let level, let content):
            MarkdownHeading(level: level, content: content)
        case .paragraph(let content):
            MarkdownParagraph(content: content)
        case .quote(let blocks):
            MarkdownQuote(blocks: blocks)
        case .list(let list):
            MarkdownListView(list: list)
        case .code(let language, let text):
            MarkdownCode(
                title: title(MarkdownText.codeTitle(language)),
                text: MarkdownText.highlighted(text, language: language))
        case .math(let text):
            MarkdownCode(title: Text("Formula"), text: AttributedString(text))
        case .table(let table):
            MarkdownTableView(table: table)
        case .details(let summary, let blocks):
            MarkdownDetails(summary: summary, blocks: blocks)
        case .rule:
            Divider()
        case .html(let html):
            Text(verbatim: html)
                .font(MarkdownStyle.codeFont)
                .foregroundStyle(.secondary)
                .markdownSelectable()
        }
    }

    private func title(_ title: MarkdownText.CodeTitle?) -> Text? {
        switch title {
        case .diagram: Text("Diagram")
        case .language(let language): Text(verbatim: language)
        case nil: nil
        }
    }
}

private struct MarkdownHeading: View {
    @Environment(\.markdownFootnotes) private var footnotes
    let level: Int
    let content: [MarkdownInline]

    var body: some View {
        Text(MarkdownText.attributed(content, style: style, bold: true, footnotes: footnotes))
            .font(font)
            .fontDesign(nil)
            .foregroundStyle(level == 6 ? .secondary : .primary)
            .padding(.top, level <= 2 ? .spaceS : 0)
            .accessibilityAddTraits(.isHeader)
            .markdownSelectable()
    }

    private var style: Font.TextStyle {
        switch level {
        case 1: .title
        case 2: .title2
        case 3: .title3
        case 4: .headline
        default: .subheadline
        }
    }

    private var font: Font {
        switch level {
        case 1: .titleLarge
        case 2: .titleMedium
        case 3: .title3.weight(.semibold)
        case 4: .headline
        default: .subheadline.weight(.semibold)
        }
    }
}

struct MarkdownParagraph: View {
    @Environment(\.markdownFootnotes) private var footnotes
    let content: [MarkdownInline]

    var body: some View {
        if MarkdownText.isImageOnly(content) {
            VStack(alignment: .leading, spacing: .spaceS) {
                ForEach(Array(content.enumerated()), id: \.offset) { _, inline in
                    if case .image(let source, _, let alt) = inline {
                        MarkdownImage(source: source, alt: alt)
                    }
                }
            }
        } else {
            Text(MarkdownText.attributed(content, footnotes: footnotes))
                .font(.body)
                .fontDesign(nil)
                .fixedSize(horizontal: false, vertical: true)
                .markdownSelectable()
        }
    }
}

private struct MarkdownQuote: View {
    @Environment(\.appTint) private var appTint
    let blocks: [MarkdownBlock]

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            MarkdownBlocks(blocks: blocks)
        }
        .foregroundStyle(.secondary)
        .padding(.leading, .spaceL)
        .overlay(alignment: .leading) {
            Capsule().fill(appTint).frame(width: .space2XS)
        }
    }
}

extension View {
    @ViewBuilder func markdownSelectable() -> some View {
        #if os(tvOS)
            self
        #else
            textSelection(.enabled)
        #endif
    }

    @ViewBuilder func markdownFocusable(_ isFocusable: Bool) -> some View {
        #if os(tvOS)
            if isFocusable {
                focusable()
            } else {
                self
            }
        #else
            self
        #endif
    }
}

extension MarkdownBlock {
    public var receivesFocus: Bool {
        if case .details = self { false } else { true }
    }
}
