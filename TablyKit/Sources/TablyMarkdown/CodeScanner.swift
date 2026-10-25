import Foundation

struct CodeScanner {
    let characters: [Character]
    let syntax: CodeSyntax
    var index = 0
    var tokens: [CodeToken] = []

    mutating func scan() -> [CodeToken] {
        while index < characters.count {
            let start = index
            readToken()
            if index == start {
                append(.plain, String(characters[index]))
                index += 1
            }
        }
        return tokens
    }

    private mutating func readToken() {
        if let block = syntax.blockComment, starts(with: block.open) {
            readUntil(block.close, kind: .comment, skipping: block.open.count)
        } else if let marker = syntax.lineComments.first(where: { starts(with: $0) }) {
            readLine(skipping: marker.count)
        } else if syntax.quotes.contains(characters[index]) {
            readString(characters[index])
        } else if characters[index].isASCII, characters[index].isNumber,
            !isIdentifier(at: index - 1)
        {
            readWhile(.number) { $0.isHexDigit || $0 == "." || $0 == "_" || $0 == "x" }
        } else if isIdentifierStart(characters[index]) {
            readWord()
        } else {
            append(.plain, String(characters[index]))
            index += 1
        }
    }

    private func starts(with marker: String) -> Bool {
        characters[index...].starts(with: marker)
    }

    private mutating func readUntil(_ close: String, kind: CodeToken.Kind, skipping open: Int) {
        let start = index
        index += open
        while index < characters.count && !starts(with: close) { index += 1 }
        index = min(characters.count, index + close.count)
        append(kind, String(characters[start..<index]))
    }

    private mutating func readLine(skipping marker: Int) {
        let start = index
        index += marker
        while index < characters.count && characters[index] != "\n" { index += 1 }
        append(.comment, String(characters[start..<index]))
    }

    private mutating func readString(_ quote: Character) {
        let start = index
        index += 1
        while index < characters.count {
            let character = characters[index]
            if character == "\\" {
                index += 2
                continue
            }
            index += 1
            if character == quote || (character == "\n" && quote != "`") { break }
        }
        index = min(index, characters.count)
        append(.string, String(characters[start..<index]))
    }

    private mutating func readWhile(_ kind: CodeToken.Kind, _ accepts: (Character) -> Bool) {
        let start = index
        while index < characters.count && accepts(characters[index]) { index += 1 }
        append(kind, String(characters[start..<index]))
    }

    private mutating func readWord() {
        let start = index
        index += 1
        while index < characters.count && isIdentifier(at: index) { index += 1 }
        let word = String(characters[start..<index])
        let key = syntax.caseSensitive ? word : word.lowercased()
        if syntax.keywords.contains(key) {
            append(.keyword, word)
        } else if syntax.capitalizedTypes, word.first?.isUppercase == true {
            append(.type, word)
        } else {
            append(.plain, word)
        }
    }

    private func isIdentifierStart(_ character: Character) -> Bool {
        character.isLetter || character == "_" || character == "$" || character == "@"
    }

    private func isIdentifier(at position: Int) -> Bool {
        guard characters.indices.contains(position) else { return false }
        let character = characters[position]
        return character.isLetter || character.isNumber || character == "_" || character == "$"
    }

    private mutating func append(_ kind: CodeToken.Kind, _ text: String) {
        guard !text.isEmpty else { return }
        if let last = tokens.last, last.kind == kind, kind == .plain {
            tokens[tokens.count - 1].text += text
        } else {
            tokens.append(CodeToken(kind, text))
        }
    }
}
