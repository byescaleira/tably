import Foundation

enum Emphasis {
    private struct Bottom: Hashable {
        let character: Character
        let canOpen: Bool
        let remainder: Int
    }

    static func resolve(_ pieces: [InlinePiece]) -> [MarkdownInline] {
        var items: [InlinePiece?] = pieces
        var depths = pieces.map { piece in
            if case .node(let node) = piece { node.nesting } else { 0 }
        }
        var bottoms: [Bottom: Int] = [:]
        var closerIndex = 0
        while closerIndex < items.count {
            guard case .delimiter(var closer) = items[closerIndex], closer.canClose else {
                closerIndex += 1
                continue
            }
            let bottom = Bottom(
                character: closer.character, canOpen: closer.canOpen,
                remainder: closer.character == "~" ? closer.length : closer.length % 3)
            guard
                let openerIndex = opener(
                    for: closer, in: items, before: closerIndex, above: bottoms[bottom] ?? -1),
                case .delimiter(var opener) = items[openerIndex]
            else {
                bottoms[bottom] = closerIndex - 1
                closerIndex += 1
                continue
            }
            let inside = (openerIndex + 1)..<closerIndex
            let depth = (depths[inside].max() ?? 0) + 1
            guard depth <= ParseContext.maximumDepth else {
                bottoms[bottom] = closerIndex - 1
                closerIndex += 1
                continue
            }
            let used =
                closer.character == "~"
                ? opener.count : (opener.count >= 2 && closer.count >= 2 ? 2 : 1)
            let inner = flatten(items[inside].compactMap { $0 })
            opener.count -= used
            closer.count -= used
            for index in inside {
                items[index] = nil
                depths[index] = 0
            }
            items[openerIndex] = opener.count > 0 ? .delimiter(opener) : nil
            items[closerIndex] = closer.count > 0 ? .delimiter(closer) : nil
            if !inside.isEmpty {
                items[inside.lowerBound] = .node(
                    closer.character == "~"
                        ? .strikethrough(inner) : used == 2 ? .strong(inner) : .emphasis(inner))
                depths[inside.lowerBound] = depth
            }
            if closer.count == 0 { closerIndex += 1 }
        }
        return flatten(items.compactMap { $0 })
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
        for closer: InlinePiece.Delimiter, in items: [InlinePiece?], before index: Int,
        above bottom: Int
    ) -> Int? {
        var probe = index - 1
        while probe > bottom {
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
        if closer.character == "~" { return opener.count == closer.count }
        guard opener.canClose || closer.canOpen else { return true }
        let sum = opener.length + closer.length
        return sum % 3 != 0 || (opener.length % 3 == 0 && closer.length % 3 == 0)
    }
}

extension MarkdownInline {
    var nesting: Int {
        switch self {
        case .emphasis(let content), .strong(let content), .strikethrough(let content),
            .raised(let content), .lowered(let content), .highlight(let content),
            .link(_, _, let content):
            1 + (content.map(\.nesting).max() ?? 0)
        default: 0
        }
    }
}
