import Foundation

extension MarkdownDocument {
    public var translatableTexts: [String] {
        var texts: [String] = []
        _ = replacingTranslatableTexts {
            texts.append($0)
            return $0
        }
        return texts
    }

    public func translated(_ translations: [String]) -> MarkdownDocument {
        var remaining = translations.makeIterator()
        return replacingTranslatableTexts { remaining.next() ?? $0 }
    }

    func replacingTranslatableTexts(_ transform: (String) -> String) -> MarkdownDocument {
        withoutActuallyEscaping(transform) { transform in
            let replacer = TranslatableReplacer(transform: transform)
            return MarkdownDocument(
                blocks: replacer.blocks(blocks),
                footnotes: footnotes.map {
                    MarkdownFootnote(label: $0.label, blocks: replacer.blocks($0.blocks))
                })
        }
    }
}

private struct TranslatableReplacer {
    let transform: (String) -> String

    func blocks(_ blocks: [MarkdownBlock]) -> [MarkdownBlock] {
        blocks.map { block($0) }
    }

    func block(_ block: MarkdownBlock) -> MarkdownBlock {
        switch block {
        case .heading(let level, let content):
            .heading(level: level, content: inlines(content))
        case .paragraph(let content):
            .paragraph(inlines(content))
        case .quote(let children):
            .quote(blocks(children))
        case .list(let list):
            .list(
                MarkdownList(
                    ordered: list.ordered, start: list.start, isTight: list.isTight,
                    items: list.items.map {
                        MarkdownListItem(task: $0.task, blocks: blocks($0.blocks))
                    }))
        case .table(let table):
            .table(
                MarkdownTable(
                    alignments: table.alignments, header: table.header.map { inlines($0) },
                    rows: table.rows.map { row in row.map { inlines($0) } }))
        case .details(let summary, let children):
            .details(summary: inlines(summary), blocks: blocks(children))
        case .code, .math, .rule, .html:
            block
        }
    }

    func inlines(_ content: [MarkdownInline]) -> [MarkdownInline] {
        var result: [MarkdownInline] = []
        var run = ""
        for inline in content {
            if Self.isPlain(inline) {
                run += inline.plainText
                continue
            }
            flush(&run, into: &result)
            result.append(self.inline(inline))
        }
        flush(&run, into: &result)
        return result
    }

    func inline(_ inline: MarkdownInline) -> MarkdownInline {
        switch inline {
        case .emphasis(let content): .emphasis(inlines(content))
        case .strong(let content): .strong(inlines(content))
        case .strikethrough(let content): .strikethrough(inlines(content))
        case .highlight(let content): .highlight(inlines(content))
        case .link(let destination, let title, let content):
            .link(destination: destination, title: title, content: inlines(content))
        case .text, .code, .image, .lineBreak, .footnoteReference, .math, .raised, .lowered,
            .keyboard:
            inline
        }
    }

    private func flush(_ run: inout String, into result: inout [MarkdownInline]) {
        guard !run.isEmpty else { return }
        result.append(.text(text(run)))
        run = ""
    }

    private func text(_ original: String) -> String {
        let core = original.trimmingCharacters(in: .whitespacesAndNewlines)
        guard core.contains(where: \.isLetter) else { return original }
        let leading = original.prefix { $0.isWhitespace }
        let trailing = String(original.reversed().prefix { $0.isWhitespace }.reversed())
        return leading + transform(core) + trailing
    }

    private static func isPlain(_ inline: MarkdownInline) -> Bool {
        switch inline {
        case .text: true
        case .emphasis(let content), .strong(let content), .strikethrough(let content),
            .highlight(let content):
            content.allSatisfy(isPlain)
        default: false
        }
    }
}
