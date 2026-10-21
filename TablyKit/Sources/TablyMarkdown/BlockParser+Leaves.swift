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
        var content: [String] = []
        while index < lines.count, !lines[index].isBlankLine {
            content.append(lines[index])
            index += 1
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
}
