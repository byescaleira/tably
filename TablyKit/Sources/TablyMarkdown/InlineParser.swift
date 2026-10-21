import Foundation

final class InlineParser {
    let characters: [Character]
    let context: ParseContext
    var position = 0
    var pieces: [InlinePiece] = []
    var buffer = ""

    private init(_ text: String, context: ParseContext) {
        characters = Array(text)
        self.context = context
    }

    static func parse(_ text: String, context: ParseContext) -> [MarkdownInline] {
        let parser = InlineParser(text, context: context)
        parser.scan()
        return InlineText.decorate(HTMLInline.resolve(parser.pieces))
    }

    private func scan() {
        while position < characters.count {
            switch characters[position] {
            case "\\": readEscape()
            case "`": readCode()
            case "*", "_", "~": readDelimiter()
            case "[": readOpenBracket(isImage: false)
            case "!" where next == "[": readOpenBracket(isImage: true)
            case "]": readCloseBracket()
            case "<": readAngle()
            case "&": readEntity()
            case "$": readMath()
            case "\n": readLineBreak()
            default:
                buffer.append(characters[position])
                position += 1
            }
        }
        flush()
    }

    var next: Character? { character(at: position + 1) }

    func character(at index: Int) -> Character? {
        characters.indices.contains(index) ? characters[index] : nil
    }

    func flush() {
        guard !buffer.isEmpty else { return }
        pieces.append(.node(.text(buffer)))
        buffer = ""
    }

    func append(_ piece: InlinePiece) {
        flush()
        pieces.append(piece)
    }

    private func readEscape() {
        if let next, next.isASCIIPunctuation {
            buffer.append(next)
            position += 2
        } else if next == "\n" {
            position += 1
            readLineBreak()
        } else {
            buffer.append("\\")
            position += 1
        }
    }

    private func readLineBreak() {
        while buffer.last == " " { buffer.removeLast() }
        append(.node(.lineBreak))
        position += 1
        while character(at: position) == " " { position += 1 }
    }

    private func readDelimiter() {
        let mark = characters[position]
        var end = position
        while character(at: end) == mark { end += 1 }
        let before = character(at: position - 1) ?? " "
        let after = character(at: end) ?? " "
        let leftFlanking =
            !after.isWhitespace
            && (!after.isMarkdownPunctuation || before.isWhitespace || before.isMarkdownPunctuation)
        let rightFlanking =
            !before.isWhitespace
            && (!before.isMarkdownPunctuation || after.isWhitespace || after.isMarkdownPunctuation)
        let canOpen =
            mark == "_"
            ? leftFlanking && (!rightFlanking || before.isMarkdownPunctuation) : leftFlanking
        let canClose =
            mark == "_"
            ? rightFlanking && (!leftFlanking || after.isMarkdownPunctuation) : rightFlanking
        append(
            .delimiter(
                InlinePiece.Delimiter(
                    character: mark, count: end - position, canOpen: canOpen, canClose: canClose)))
        position = end
    }
}
