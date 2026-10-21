import Foundation

extension BlockParser {
    func readIndentedCode() {
        var content: [String] = []
        while index < lines.count, lines[index].isBlankLine || lines[index].indentation >= 4 {
            content.append(lines[index].droppingIndentation(4))
            index += 1
        }
        while content.last?.isBlankLine == true { content.removeLast() }
        blocks.append(.code(language: nil, text: content.joined(separator: "\n")))
    }

    func readFencedCode(_ fence: BlockSyntax.Fence) {
        index += 1
        var content: [String] = []
        while index < lines.count {
            let line = lines[index]
            index += 1
            if BlockSyntax.closes(fence, line) { break }
            content.append(line.droppingIndentation(fence.indent))
        }
        blocks.append(.code(language: fence.language, text: content.joined(separator: "\n")))
    }

    func readMath() {
        index += 1
        var content: [String] = []
        while index < lines.count {
            let line = lines[index]
            index += 1
            if BlockSyntax.isMathFence(line) { break }
            content.append(line)
        }
        blocks.append(
            .math(content.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)))
    }

    func readHTML() {
        if lines[index].withoutIndentation.prefixMatch(of: context.patterns.detailsTag) != nil {
            readDetails()
            return
        }
        var content: [String] = []
        if let name = HTMLSyntax.droppedTag(lines[index]) {
            while index < lines.count {
                content.append(lines[index])
                index += 1
                if content.last?.lowercased().contains("</\(name)") == true { break }
            }
        } else {
            while index < lines.count, !lines[index].isBlankLine {
                content.append(lines[index])
                index += 1
            }
        }
        blocks.append(.html(content.joined(separator: "\n")))
    }

    func readTable(_ alignments: [MarkdownTable.Alignment]) {
        let header = paragraph.removeLast()
        closeParagraph()
        index += 1
        var rows: [[[MarkdownInline]]] = []
        while index < lines.count, endsTable(lines[index]) == false {
            rows.append(row(lines[index], columns: alignments.count))
            index += 1
        }
        blocks.append(
            .table(
                MarkdownTable(
                    alignments: alignments, header: row(header, columns: alignments.count),
                    rows: rows)))
    }

    private func endsTable(_ line: String) -> Bool {
        line.isBlankLine || BlockSyntax.isQuote(line) || BlockSyntax.fence(line) != nil
            || BlockSyntax.heading(line) != nil || BlockSyntax.isThematicBreak(line)
            || BlockSyntax.isMathFence(line) || HTMLSyntax.startsBlock(line, interrupting: true)
    }

    private func row(_ line: String, columns: Int) -> [[MarkdownInline]] {
        var cells = TableSyntax.cells(line)
        if cells.count > columns { cells.removeLast(cells.count - columns) }
        while cells.count < columns { cells.append("") }
        return cells.map { context.raw($0) }
    }

    private func readDetails() {
        var collected: [String] = []
        var depth = 0
        var fence: BlockSyntax.Fence?
        while index < lines.count {
            let line = lines[index]
            collected.append(line)
            index += 1
            if let open = fence {
                if BlockSyntax.closes(open, line) { fence = nil }
                continue
            }
            if let opening = BlockSyntax.fence(line) {
                fence = opening
                continue
            }
            let markup = line.lowercased().replacing(context.patterns.codeSpan, with: "")
            depth += markup.matches(of: context.patterns.detailsTag).count
            depth -= markup.components(separatedBy: "</details>").count - 1
            if depth <= 0 { break }
        }
        var text = collected.joined(separator: "\n")
        if let open = text.firstMatch(of: context.patterns.detailsOpen) {
            text.removeSubrange(open.range)
        }
        if let close = text.ranges(of: context.patterns.detailsClose).last {
            text.removeSubrange(close)
        }
        var summary = ""
        if let open = text.range(of: "<summary", options: .caseInsensitive),
            let openEnd = text[open.upperBound...].firstIndex(of: ">"),
            let close = text.range(
                of: "</summary>", options: .caseInsensitive, range: openEnd..<text.endIndex)
        {
            summary = String(text[text.index(after: openEnd)..<close.lowerBound])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            text.removeSubrange(open.lowerBound..<close.upperBound)
        }
        blocks.append(
            .details(
                summary: context.raw(summary),
                blocks: BlockParser.parse(SourceLines.split(text), context: context)))
    }
}
