import Foundation

enum BlockSyntax {
    struct Fence {
        let character: Character
        let length: Int
        let indent: Int
        let language: String?
    }

    struct ListMarker {
        let ordered: Bool
        let symbol: Character
        let start: Int
        let offset: Int
        let content: String
    }

    static func heading(_ line: String) -> (level: Int, text: String)? {
        guard line.indentation <= 3 else { return nil }
        let rest = line.withoutIndentation
        let level = rest.prefix { $0 == "#" }.count
        guard (1...6).contains(level) else { return nil }
        let after = rest.dropFirst(level)
        guard after.isEmpty || after.first == " " else { return nil }
        var text = String(after).trimmedSpaces
        if text.allSatisfy({ $0 == "#" }) {
            text = ""
        } else if let last = text.lastIndex(where: { $0 != "#" }),
            last < text.index(before: text.endIndex),
            text[last] == " "
        {
            text = String(text[..<last]).trimmedSpaces
        }
        return (level, text)
    }

    static func isThematicBreak(_ line: String) -> Bool {
        guard line.indentation <= 3 else { return false }
        let marks = line.filter { $0 != " " }
        guard marks.count >= 3, let first = marks.first, "*-_".contains(first) else { return false }
        return marks.allSatisfy { $0 == first }
    }

    static func setextLevel(_ line: String) -> Int? {
        guard line.indentation <= 3 else { return nil }
        let marks = line.trimmedSpaces
        guard let first = marks.first, first == "=" || first == "-",
            marks.allSatisfy({ $0 == first })
        else { return nil }
        return first == "=" ? 1 : 2
    }

    static func fence(_ line: String) -> Fence? {
        let indent = line.indentation
        guard indent <= 3 else { return nil }
        let rest = line.dropFirst(indent)
        guard let character = rest.first, character == "`" || character == "~" else { return nil }
        let length = rest.prefix { $0 == character }.count
        guard length >= 3 else { return nil }
        let info = rest.dropFirst(length).trimmingCharacters(in: .whitespaces)
        if character == "`" && info.contains("`") { return nil }
        let language = info.split(separator: " ").first.map(String.init)
        return Fence(character: character, length: length, indent: indent, language: language)
    }

    static func closes(_ fence: Fence, _ line: String) -> Bool {
        guard line.indentation <= 3 else { return false }
        let marks = line.trimmedSpaces
        return marks.count >= fence.length && marks.allSatisfy { $0 == fence.character }
    }

    static func isQuote(_ line: String) -> Bool {
        line.indentation <= 3 && line.withoutIndentation.first == ">"
    }

    static func quoteContent(_ line: String) -> String {
        var rest = Substring(line.withoutIndentation).dropFirst()
        if rest.first == " " { rest = rest.dropFirst() }
        return String(rest)
    }

    static func isMathFence(_ line: String) -> Bool {
        line.indentation <= 3 && line.trimmedSpaces == "$$"
    }

    static func listMarker(_ line: String) -> ListMarker? {
        let indent = line.indentation
        guard indent <= 3 else { return nil }
        let rest = line.dropFirst(indent)
        guard let first = rest.first else { return nil }
        var width = 0
        var ordered = false
        var symbol = first
        var start = 1
        if "-+*".contains(first) {
            width = 1
        } else {
            let digits = rest.prefix { $0.isASCII && $0.isNumber }
            guard (1...9).contains(digits.count),
                let delimiter = rest.dropFirst(digits.count).first,
                delimiter == "." || delimiter == ")"
            else { return nil }
            width = digits.count + 1
            ordered = true
            symbol = delimiter
            start = Int(digits) ?? 1
        }
        let after = rest.dropFirst(width)
        if after.allSatisfy({ $0 == " " }) {
            return ListMarker(
                ordered: ordered, symbol: symbol, start: start, offset: indent + width + 1,
                content: "")
        }
        guard after.first == " " else { return nil }
        let spaces = after.prefix { $0 == " " }.count
        let gap = spaces >= 5 ? 1 : spaces
        let offset = indent + width + gap
        return ListMarker(
            ordered: ordered, symbol: symbol, start: start, offset: offset,
            content: String(line.dropFirst(offset)))
    }

    static func interruptsParagraph(_ line: String) -> Bool {
        if heading(line) != nil || fence(line) != nil || isQuote(line) || isThematicBreak(line)
            || isMathFence(line) || HTMLSyntax.startsBlock(line, interrupting: true)
        {
            return true
        }
        guard let marker = listMarker(line), !marker.content.isBlankLine else { return false }
        return !marker.ordered || marker.start == 1
    }

    static func footnoteDefinition(_ line: String) -> (label: String, text: String)? {
        guard line.indentation <= 3,
            let match = line.withoutIndentation.wholeMatch(of: /\[\^([^\]\s]+)\]:[ ]?(.*)/)
        else { return nil }
        return (String(match.output.1), String(match.output.2))
    }

    static func referenceDefinition(_ line: String) -> (
        label: String, reference: MarkdownReference
    )? {
        guard line.indentation <= 3,
            let match = line.withoutIndentation.wholeMatch(
                of:
                    /\[([^\]^][^\]]*)\]:[ ]*(<[^>]*>|\S+)(?:[ ]+(?:"([^"]*)"|'([^']*)'|\(([^)]*)\)))?[ ]*/
            )
        else { return nil }
        var destination = String(match.output.2)
        if destination.hasPrefix("<") && destination.hasSuffix(">") {
            destination = String(destination.dropFirst().dropLast())
        }
        let title = (match.output.3 ?? match.output.4 ?? match.output.5).map(String.init)
        return (
            MarkdownReference.normalize(String(match.output.1)),
            MarkdownReference(destination: destination, title: title)
        )
    }
}
