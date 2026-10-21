import Foundation

final class BlockParser {
    let lines: [String]
    let context: ParseContext
    var index = 0
    var blocks: [MarkdownBlock] = []
    var paragraph: [String] = []

    private init(lines: [String], context: ParseContext) {
        self.lines = lines
        self.context = context
    }

    static func parse(_ lines: [String], context: ParseContext) -> [MarkdownBlock] {
        guard context.descend() else {
            let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? [] : [.paragraph(context.raw(text))]
        }
        defer { context.ascend() }
        return BlockParser(lines: lines, context: context).run()
    }

    private func run() -> [MarkdownBlock] {
        while index < lines.count { step(lines[index]) }
        closeParagraph()
        return blocks
    }

    private func step(_ line: String) {
        if line.isBlankLine {
            closeParagraph()
            index += 1
        } else if paragraph.isEmpty && line.indentation >= 4 {
            readIndentedCode()
        } else if let alignments = tableAlignments(for: line) {
            readTable(alignments)
        } else if !paragraph.isEmpty, let level = BlockSyntax.setextLevel(line) {
            let text = paragraph.joined(separator: "\n").trimmedSpaces
            paragraph = []
            blocks.append(.heading(level: level, content: context.raw(text)))
            index += 1
        } else if !readOpeningBlock(line) {
            readParagraphLine(line)
        }
    }

    private func readOpeningBlock(_ line: String) -> Bool {
        if let fence = BlockSyntax.fence(line) {
            closeParagraph()
            readFencedCode(fence)
        } else if BlockSyntax.isMathFence(line) {
            closeParagraph()
            readMath()
        } else if let heading = BlockSyntax.heading(line) {
            closeParagraph()
            blocks.append(.heading(level: heading.level, content: context.raw(heading.text)))
            index += 1
        } else if BlockSyntax.isThematicBreak(line) {
            closeParagraph()
            blocks.append(.rule)
            index += 1
        } else if BlockSyntax.isQuote(line) {
            closeParagraph()
            readQuote()
        } else if let marker = BlockSyntax.listMarker(line),
            paragraph.isEmpty || BlockSyntax.interruptsParagraph(line)
        {
            closeParagraph()
            readList(startingWith: marker)
        } else if HTMLSyntax.startsBlock(line, interrupting: !paragraph.isEmpty) {
            closeParagraph()
            readHTML()
        } else {
            return false
        }
        return true
    }

    private func readParagraphLine(_ line: String) {
        if paragraph.isEmpty,
            let note = BlockSyntax.footnoteDefinition(line, patterns: context.patterns)
        {
            readFootnote(label: note.label, firstLine: note.text)
        } else if paragraph.isEmpty,
            let definition = BlockSyntax.referenceDefinition(line, patterns: context.patterns)
        {
            context.define(definition.label, definition.reference)
            index += 1
        } else {
            paragraph.append(line.withoutIndentation)
            index += 1
        }
    }

    func closeParagraph() {
        guard !paragraph.isEmpty else { return }
        let text = paragraph.joined(separator: "\n").trimmingCharacters(in: .whitespaces)
        paragraph = []
        blocks.append(.paragraph(context.raw(text)))
    }

    func continuesParagraph(after previous: String, with line: String) -> Bool {
        !previous.isBlankLine && BlockSyntax.fence(previous) == nil
            && BlockSyntax.heading(previous) == nil && !BlockSyntax.isThematicBreak(previous)
            && !BlockSyntax.interruptsParagraph(line)
    }

    private func tableAlignments(for line: String) -> [MarkdownTable.Alignment]? {
        guard let header = paragraph.last, header.contains("|"),
            let alignments = TableSyntax.alignments(line, patterns: context.patterns),
            TableSyntax.cells(header).count == alignments.count
        else { return nil }
        return alignments
    }
}
