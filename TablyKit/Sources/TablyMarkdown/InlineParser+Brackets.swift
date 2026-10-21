import Foundation

extension InlineParser {
    func readOpenBracket(isImage: Bool) {
        if !isImage, next == "^", let (label, end) = footnoteReference() {
            append(.node(.footnoteReference(label)))
            position = end
            return
        }
        let width = isImage ? 2 : 1
        append(
            .opener(InlinePiece.Opener(isImage: isImage, start: position + width, isActive: true)))
        position += width
    }

    func readCloseBracket() {
        flush()
        guard
            let openerIndex = pieces.lastIndex(where: {
                if case .opener = $0 { true } else { false }
            }),
            case .opener(let opener) = pieces[openerIndex]
        else {
            buffer.append("]")
            position += 1
            return
        }
        let label = String(characters[opener.start..<position])
        position += 1
        guard opener.isActive, let target = inlineTarget() ?? referenceTarget(label: label) else {
            pieces[openerIndex] = .node(.text(opener.isImage ? "![" : "["))
            buffer.append("]")
            return
        }
        let content = HTMLInline.resolve(Array(pieces[(openerIndex + 1)...]))
        pieces.removeSubrange(openerIndex...)
        if opener.isImage {
            pieces.append(
                .node(
                    .image(
                        source: target.destination, title: target.title,
                        alt: content.map(\.plainText).joined())))
        } else {
            pieces.append(
                .node(.link(destination: target.destination, title: target.title, content: content))
            )
            for index in pieces.indices {
                if case .opener(var earlier) = pieces[index], !earlier.isImage {
                    earlier.isActive = false
                    pieces[index] = .opener(earlier)
                }
            }
        }
    }

    private func footnoteReference() -> (String, Int)? {
        var end = position + 2
        var label = ""
        while let character = character(at: end), character != "]" {
            guard !character.isWhitespace else { return nil }
            label.append(character)
            end += 1
        }
        guard character(at: end) == "]", !label.isEmpty,
            context.footnotes.contains(where: { $0.label == label })
        else { return nil }
        return (label, end + 1)
    }

    private func inlineTarget() -> MarkdownReference? {
        guard character(at: position) == "(" else { return nil }
        var index = position + 1
        skipSpaces(&index)
        var destination = ""
        if character(at: index) == "<" {
            index += 1
            while let character = character(at: index), character != ">", character != "\n" {
                destination.append(character)
                index += 1
            }
            guard character(at: index) == ">" else { return nil }
            index += 1
        } else {
            var depth = 0
            while let character = character(at: index), !character.isWhitespace {
                if character == "(" { depth += 1 }
                if character == ")" {
                    if depth == 0 { break }
                    depth -= 1
                }
                if character == "\\", let escaped = self.character(at: index + 1) {
                    destination.append(character)
                    destination.append(escaped)
                    index += 2
                    continue
                }
                destination.append(character)
                index += 1
            }
        }
        let beforeTitle = index
        skipSpaces(&index)
        var title: String?
        if index > beforeTitle, let open = character(at: index), "\"'(".contains(open) {
            let close: Character = open == "(" ? ")" : open
            var text = ""
            index += 1
            while let character = character(at: index), character != close {
                text.append(character)
                index += 1
            }
            guard character(at: index) == close else { return nil }
            title = HTMLEntities.unescape(text)
            index += 1
            skipSpaces(&index)
        }
        guard character(at: index) == ")" else { return nil }
        position = index + 1
        return MarkdownReference(destination: HTMLEntities.unescape(destination), title: title)
    }

    private func referenceTarget(label: String) -> MarkdownReference? {
        var key = label
        var end = position
        if character(at: position) == "[" {
            var inner = ""
            var index = position + 1
            while let character = character(at: index), character != "]" {
                inner.append(character)
                index += 1
            }
            guard character(at: index) == "]" else { return nil }
            if !inner.isEmpty { key = inner }
            end = index + 1
        }
        guard let reference = context.references[MarkdownReference.normalize(key)] else {
            return nil
        }
        position = end
        return reference
    }

    private func skipSpaces(_ index: inout Int) {
        while let character = character(at: index), character == " " || character == "\n" {
            index += 1
        }
    }
}
