import Foundation

enum TableSyntax {
    static func alignments(_ line: String, patterns: Patterns) -> [MarkdownTable.Alignment]? {
        guard line.contains("|") || line.contains("-") else { return nil }
        let cells = cells(line)
        guard !cells.isEmpty else { return nil }
        var alignments: [MarkdownTable.Alignment] = []
        for cell in cells {
            guard cell.wholeMatch(of: patterns.delimiterCell) != nil else { return nil }
            switch (cell.hasPrefix(":"), cell.hasSuffix(":")) {
            case (true, true): alignments.append(.center)
            case (true, false): alignments.append(.leading)
            case (false, true): alignments.append(.trailing)
            case (false, false): alignments.append(.none)
            }
        }
        return alignments
    }

    static func cells(_ line: String) -> [String] {
        var text = Substring(line.trimmedSpaces)
        if text.hasPrefix("|") { text = text.dropFirst() }
        if text.hasSuffix("|") && !text.hasSuffix("\\|") { text = text.dropLast() }
        var cells: [String] = []
        var current = ""
        var escaped = false
        var ticks = 0
        for character in text {
            if escaped {
                current.append(character)
                escaped = false
            } else if character == "\\" {
                current.append(character)
                escaped = true
            } else if character == "`" {
                ticks = ticks == 0 ? 1 : 0
                current.append(character)
            } else if character == "|" && ticks == 0 {
                cells.append(current.trimmedSpaces)
                current = ""
            } else {
                current.append(character)
            }
        }
        cells.append(current.trimmedSpaces)
        return cells
    }
}
