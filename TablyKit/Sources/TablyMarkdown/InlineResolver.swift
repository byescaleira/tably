import Foundation

enum InlineResolver {
    static func resolve(_ blocks: [MarkdownBlock], context: ParseContext) -> [MarkdownBlock] {
        blocks.compactMap { resolve($0, context: context) }
    }

    private static func resolve(_ block: MarkdownBlock, context: ParseContext) -> MarkdownBlock? {
        switch block {
        case .heading(let level, let content):
            return .heading(level: level, content: inlines(content, context: context))
        case .paragraph(let content):
            return .paragraph(inlines(content, context: context))
        case .quote(let blocks):
            return .quote(resolve(blocks, context: context))
        case .list(var list):
            list.items = list.items.map {
                MarkdownListItem(task: $0.task, blocks: resolve($0.blocks, context: context))
            }
            return .list(list)
        case .table(var table):
            table.header = table.header.map { inlines($0, context: context) }
            table.rows = table.rows.map { $0.map { inlines($0, context: context) } }
            return .table(table)
        case .details(let summary, let blocks):
            return .details(
                summary: inlines(summary, context: context),
                blocks: resolve(blocks, context: context))
        case .html(let html):
            let content = InlineParser.parse(html, context: context).trimmingBreaks
            return content.isEmpty ? nil : .paragraph(content)
        case .code, .math, .rule:
            return block
        }
    }

    private static func inlines(_ raw: [MarkdownInline], context: ParseContext) -> [MarkdownInline]
    {
        guard case .text(let text) = raw.first, raw.count == 1 else { return raw }
        return InlineParser.parse(text, context: context)
    }
}

extension Array where Element == MarkdownInline {
    var trimmingBreaks: [MarkdownInline] {
        var content = self
        while let first = content.first, first == .lineBreak || first.isBlankText {
            content.removeFirst()
        }
        while let last = content.last, last == .lineBreak || last.isBlankText {
            content.removeLast()
        }
        return content
    }
}

extension MarkdownInline {
    var isBlankText: Bool {
        if case .text(let text) = self { text.allSatisfy(\.isWhitespace) } else { false }
    }
}
