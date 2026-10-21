import Foundation

enum Emphasis {
    static func resolve(_ pieces: [InlinePiece]) -> [MarkdownInline] {
        var items = pieces
        var closerIndex = 0
        while closerIndex < items.count {
            guard case .delimiter(var closer) = items[closerIndex], closer.canClose,
                let openerIndex = opener(for: closer, in: items, before: closerIndex),
                case .delimiter(var opener) = items[openerIndex]
            else {
                closerIndex += 1
                continue
            }
            let used =
                closer.character == "~"
                ? opener.count : (opener.count >= 2 && closer.count >= 2 ? 2 : 1)
            let inner = flatten(Array(items[(openerIndex + 1)..<closerIndex]))
            let node: MarkdownInline =
                closer.character == "~"
                ? .strikethrough(inner) : used == 2 ? .strong(inner) : .emphasis(inner)
            opener.count -= used
            closer.count -= used
            var replacement: [InlinePiece] = []
            if opener.count > 0 { replacement.append(.delimiter(opener)) }
            replacement.append(.node(node))
            if closer.count > 0 { replacement.append(.delimiter(closer)) }
            items.replaceSubrange(openerIndex...closerIndex, with: replacement)
            closerIndex = openerIndex + replacement.count - (closer.count > 0 ? 1 : 0)
        }
        return flatten(items)
    }

    static func flatten(_ pieces: [InlinePiece]) -> [MarkdownInline] {
        var result: [MarkdownInline] = []
        for piece in pieces {
            let inline: MarkdownInline
            switch piece {
            case .node(let node): inline = node
            case .delimiter(let delimiter):
                inline = .text(String(repeating: delimiter.character, count: delimiter.count))
            case .opener(let opener): inline = .text(opener.isImage ? "![" : "[")
            case .html: continue
            }
            if case .text(let text) = inline, case .text(let previous) = result.last {
                result[result.count - 1] = .text(previous + text)
            } else if inline != .text("") {
                result.append(inline)
            }
        }
        return result
    }

    private static func opener(
        for closer: InlinePiece.Delimiter, in items: [InlinePiece], before index: Int
    ) -> Int? {
        var probe = index - 1
        while probe >= 0 {
            if case .delimiter(let candidate) = items[probe],
                candidate.character == closer.character,
                candidate.canOpen, pairs(candidate, closer)
            {
                return probe
            }
            probe -= 1
        }
        return nil
    }

    private static func pairs(_ opener: InlinePiece.Delimiter, _ closer: InlinePiece.Delimiter)
        -> Bool
    {
        if closer.character == "~" { return opener.count == closer.count && opener.count <= 2 }
        guard opener.canClose || closer.canOpen else { return true }
        let sum = opener.count + closer.count
        return sum % 3 != 0 || (opener.count % 3 == 0 && closer.count % 3 == 0)
    }
}
