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
        openers.append(pieces.count - 1)
        position += width
    }

    func readCloseBracket() {
        flush()
        guard let openerIndex = openers.popLast(), case .opener(let opener) = pieces[openerIndex]
        else {
            buffer.append("]")
            position += 1
            return
        }
        deactivatedBelow = min(deactivatedBelow, openers.count)
        let label =
            position - opener.start > Self.labelLimit
            ? nil : String(characters[opener.start..<position])
        position += 1
        guard opener.isActive, let target = inlineTarget() ?? referenceTarget(label: label) else {
            pieces[openerIndex] = .node(.text(opener.isImage ? "![" : "["))
            buffer.append("]")
            return
        }
        let content = HTMLInline.resolve(
            Array(pieces[(openerIndex + 1)...]), patterns: context.patterns)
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
            for index in openers[deactivatedBelow...] {
                if case .opener(var earlier) = pieces[index], !earlier.isImage {
                    earlier.isActive = false
                    pieces[index] = .opener(earlier)
                }
            }
            deactivatedBelow = openers.count
        }
    }

    static let labelLimit = 999

    private func footnoteReference() -> (String, Int)? {
        guard !context.footnotes.isEmpty else { return nil }
        var end = position + 2
        var label = ""
        while let character = character(at: end), character != "]" {
            guard !character.isWhitespace, character != "[", end - position < Self.labelLimit
            else { return nil }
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
            guard let close = nextIndex(of: ">", from: index),
                nextIndex(of: "\n", from: index).map({ $0 > close }) ?? true
            else { return nil }
            destination = String(characters[index..<close])
            index = close + 1
        } else {
            var depth = 0
            while let character = character(at: index), !character.isWhitespace {
                if character == "(" {
                    depth += 1
                    guard depth <= ParseContext.maximumDepth else { return nil }
                }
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
            guard let close = nextIndex(of: open == "(" ? ")" : open, from: index + 1) else {
                return nil
            }
            title = HTMLEntities.unescape(
                String(characters[(index + 1)..<close]), patterns: context.patterns)
            index = close + 1
            skipSpaces(&index)
        }
        guard character(at: index) == ")" else { return nil }
        position = index + 1
        return MarkdownReference(
            destination: HTMLEntities.unescape(destination, patterns: context.patterns),
            title: title)
    }

    private func referenceTarget(label: String?) -> MarkdownReference? {
        guard !context.references.isEmpty else { return nil }
        var key = label
        var end = position
        if character(at: position) == "[" {
            var inner = ""
            var index = position + 1
            while let character = character(at: index), character != "]" {
                guard index - position <= Self.labelLimit else { return nil }
                inner.append(character)
                index += 1
            }
            guard character(at: index) == "]" else { return nil }
            if !inner.isEmpty { key = inner }
            end = index + 1
        }
        guard let key, let reference = context.references[MarkdownReference.normalize(key)]
        else { return nil }
        position = end
        return reference
    }

    private func skipSpaces(_ index: inout Int) {
        while let character = character(at: index), character == " " || character == "\n" {
            index += 1
        }
    }
}
