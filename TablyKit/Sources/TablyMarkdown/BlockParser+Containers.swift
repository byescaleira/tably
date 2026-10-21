import Foundation

extension BlockParser {
    func readQuote() {
        var inner: [String] = []
        while index < lines.count {
            let line = lines[index]
            if BlockSyntax.isQuote(line) {
                inner.append(BlockSyntax.quoteContent(line))
            } else if let last = inner.last, !line.isBlankLine,
                continuesParagraph(after: last, with: line)
            {
                inner.append(line)
            } else {
                break
            }
            index += 1
        }
        blocks.append(.quote(BlockParser.parse(inner, context: context)))
    }

    func readList(startingWith first: BlockSyntax.ListMarker) {
        var items: [MarkdownListItem] = []
        var isLoose = false
        var marker: BlockSyntax.ListMarker? = first
        while let current = marker {
            index += 1
            let (itemLines, blanks, blankInside) = readItem(current)
            isLoose = isLoose || blankInside
            items.append(item(itemLines))
            if index < lines.count, !BlockSyntax.isThematicBreak(lines[index]),
                let next = BlockSyntax.listMarker(lines[index]), next.ordered == first.ordered,
                next.symbol == first.symbol
            {
                isLoose = isLoose || blanks > 0
                marker = next
            } else {
                marker = nil
            }
        }
        blocks.append(
            .list(
                MarkdownList(
                    ordered: first.ordered, start: first.start, isTight: !isLoose, items: items)))
    }

    func readFootnote(label: String, firstLine: String) {
        index += 1
        var inner = [firstLine]
        var blanks = 0
        while index < lines.count {
            let line = lines[index]
            if line.isBlankLine {
                blanks += 1
            } else if line.indentation >= 4 {
                inner += Array(repeating: "", count: blanks) + [line.droppingIndentation(4)]
                blanks = 0
            } else if blanks == 0, let last = inner.last,
                BlockSyntax.footnoteDefinition(line, patterns: context.patterns) == nil,
                continuesParagraph(after: last, with: line)
            {
                inner.append(line.withoutIndentation)
            } else {
                break
            }
            index += 1
        }
        context.addFootnote(label, blocks: BlockParser.parse(inner, context: context))
    }

    private func readItem(_ marker: BlockSyntax.ListMarker) -> ([String], Int, Bool) {
        var itemLines = [marker.content]
        var blanks = 0
        var blankInside = false
        while index < lines.count {
            let line = lines[index]
            if line.isBlankLine {
                blanks += 1
            } else if line.indentation >= marker.offset {
                if blanks > 0 && itemLines.contains(where: { !$0.isBlankLine }) {
                    blankInside = true
                }
                itemLines += Array(repeating: "", count: blanks)
                itemLines.append(line.droppingIndentation(marker.offset))
                blanks = 0
            } else if blanks == 0, let last = itemLines.last,
                BlockSyntax.listMarker(line) == nil, continuesParagraph(after: last, with: line)
            {
                itemLines.append(line.withoutIndentation)
            } else {
                break
            }
            index += 1
        }
        return (itemLines, blanks, blankInside)
    }

    private func item(_ itemLines: [String]) -> MarkdownListItem {
        var itemLines = itemLines
        var task: MarkdownListItem.Task?
        if let first = itemLines.first, let match = first.prefixMatch(of: context.patterns.task) {
            task = match.output.1 == " " ? .open : .done
            itemLines[0] = String(first.dropFirst(match.output.0.count))
        }
        return MarkdownListItem(task: task, blocks: BlockParser.parse(itemLines, context: context))
    }
}
