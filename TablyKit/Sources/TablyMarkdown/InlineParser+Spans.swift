import Foundation

extension InlineParser {
    func readCode() {
        let length = run(of: "`", from: position)
        guard let close = closingRun(of: "`", length: length, from: position + length) else {
            buffer += String(repeating: "`", count: length)
            position += length
            return
        }
        var content = String(characters[(position + length)..<close]).replacingOccurrences(
            of: "\n", with: " ")
        if content.count >= 2, content.first == " ", content.last == " ",
            !content.allSatisfy({ $0 == " " })
        {
            content = String(content.dropFirst().dropLast())
        }
        append(.node(.code(content)))
        position = close + length
    }

    func readMath() {
        let length = run(of: "$", from: position)
        guard let close = closingRun(of: "$", length: length, from: position + length),
            close > position + length
        else {
            buffer += String(repeating: "$", count: length)
            position += length
            return
        }
        let content = String(characters[(position + length)..<close])
        if length == 1 && isPrice(content) {
            buffer.append("$")
            position += 1
            return
        }
        append(.node(.math(content.trimmingCharacters(in: .whitespaces))))
        position = close + length
    }

    private func angleEnd() -> Int {
        let limit = min(characters.count, position + 1_000)
        let isComment = characters[position..<limit].starts(with: "<!--")
        var quote: Character?
        var end = position + 1
        while end < limit {
            let character = characters[end]
            end += 1
            if isComment {
                if character == ">", characters[(end - 3)..<end].elementsEqual("-->") { break }
            } else if let open = quote {
                if character == open { quote = nil }
            } else if character == "\"" || character == "'" {
                quote = character
            } else if character == ">" {
                break
            }
        }
        return end
    }

    func readAngle() {
        let rest = String(characters[position..<angleEnd()])
        if let match = rest.prefixMatch(of: context.patterns.uriAutolink) {
            let destination = String(match.output.1)
            append(
                .node(.link(destination: destination, title: nil, content: [.text(destination)])))
            position += match.output.0.count
        } else if let match = rest.prefixMatch(
            of:
                context.patterns.emailAutolink
        ) {
            let address = String(match.output.1)
            append(
                .node(
                    .link(destination: "mailto:\(address)", title: nil, content: [.text(address)])))
            position += match.output.0.count
        } else if let match = rest.prefixMatch(of: context.patterns.htmlComment) {
            append(.html(String(match.output)))
            position += match.output.count
        } else if let match = rest.prefixMatch(
            of:
                context.patterns.inlineTag
        ) {
            append(.html(String(match.output)))
            position += match.output.count
        } else {
            buffer.append("<")
            position += 1
        }
    }

    func readEntity() {
        if let (text, length) = HTMLEntities.decode(
            characters, at: position, patterns: context.patterns)
        {
            buffer += text
            position += length
        } else {
            buffer.append("&")
            position += 1
        }
    }

    private func isPrice(_ content: String) -> Bool {
        guard let first = content.first, let last = content.last else { return true }
        if (first.isWhitespace && first != "\n") || (last.isWhitespace && last != "\n") {
            return true
        }
        let before = character(at: position - 1)
        return first.isNumber && content.contains(where: \.isLetter) && before?.isLetter == true
    }

    private func run(of mark: Character, from start: Int) -> Int {
        var end = start
        while character(at: end) == mark { end += 1 }
        return end - start
    }

    private func closingRun(of mark: Character, length: Int, from start: Int) -> Int? {
        var index = start
        while index < characters.count {
            if characters[index] == "\\" && mark == "$" {
                index += 2
                continue
            }
            if characters[index] == mark {
                let found = run(of: mark, from: index)
                if found == length { return index }
                index += found
            } else {
                index += 1
            }
        }
        return nil
    }
}
