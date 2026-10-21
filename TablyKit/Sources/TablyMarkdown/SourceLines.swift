import Foundation

enum SourceLines {
    static func split(_ text: String) -> [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { expandingLeadingTabs(String($0)) }
    }

    private static func expandingLeadingTabs(_ line: String) -> String {
        guard line.prefix(while: { $0 == " " || $0 == "\t" }).contains("\t") else { return line }
        var result = ""
        var column = 0
        var leading = true
        for character in line {
            if leading && character == "\t" {
                let width = 4 - column % 4
                result += String(repeating: " ", count: width)
                column += width
            } else {
                leading = leading && character == " "
                result.append(character)
                column += 1
            }
        }
        return result
    }
}

extension String {
    var isBlankLine: Bool { allSatisfy(\.isWhitespace) }

    var indentation: Int { prefix { $0 == " " }.count }

    var withoutIndentation: String { String(drop { $0 == " " }) }

    var trimmedSpaces: String { trimmingCharacters(in: .whitespaces) }

    func droppingIndentation(_ count: Int) -> String {
        String(dropFirst(Swift.min(count, indentation)))
    }
}
