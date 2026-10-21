import Foundation

enum InlineText {
    static func decorate(_ inlines: [MarkdownInline], insideLink: Bool = false) -> [MarkdownInline]
    {
        var result: [MarkdownInline] = []
        for inline in inlines {
            for piece in decorate(inline, insideLink: insideLink) {
                if case .text(let text) = piece, case .text(let previous) = result.last {
                    result[result.count - 1] = .text(previous + text)
                } else {
                    result.append(piece)
                }
            }
        }
        return result
    }

    private static func decorate(_ inline: MarkdownInline, insideLink: Bool) -> [MarkdownInline] {
        switch inline {
        case .text(let text):
            let withEmoji = emoji(text)
            return insideLink ? [.text(withEmoji)] : links(in: withEmoji)
        case .emphasis(let content): return [.emphasis(decorate(content, insideLink: insideLink))]
        case .strong(let content): return [.strong(decorate(content, insideLink: insideLink))]
        case .strikethrough(let content):
            return [.strikethrough(decorate(content, insideLink: insideLink))]
        case .raised(let content): return [.raised(decorate(content, insideLink: insideLink))]
        case .lowered(let content): return [.lowered(decorate(content, insideLink: insideLink))]
        case .highlight(let content): return [.highlight(decorate(content, insideLink: insideLink))]
        case .link(let destination, let title, let content):
            return [
                .link(
                    destination: destination, title: title,
                    content: decorate(content, insideLink: true))
            ]
        default: return [inline]
        }
    }

    static func emoji(_ text: String) -> String {
        guard text.contains(":") else { return text }
        return text.replacing(/:([a-z0-9_+\-]+):/) { match in
            EmojiShortcodes.table[String(match.output.1)] ?? String(match.output.0)
        }
    }

    static func links(in text: String) -> [MarkdownInline] {
        var result: [MarkdownInline] = []
        var cursor = text.startIndex
        let pattern =
            /(?:https?:\/\/|www\.)[^\s<]+|[A-Za-z0-9._+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+/
        for match in text.matches(of: pattern) where match.range.lowerBound >= cursor {
            if match.range.lowerBound > text.startIndex {
                let before = text[text.index(before: match.range.lowerBound)]
                guard before.isWhitespace || "*_~(".contains(before) else { continue }
            }
            let found = trimmed(String(match.output))
            guard !found.isEmpty, found.contains("."),
                let end = text.index(
                    match.range.lowerBound, offsetBy: found.count, limitedBy: text.endIndex)
            else { continue }
            if cursor < match.range.lowerBound {
                result.append(.text(String(text[cursor..<match.range.lowerBound])))
            }
            result.append(
                .link(destination: destination(found), title: nil, content: [.text(found)]))
            cursor = end
        }
        if cursor < text.endIndex { result.append(.text(String(text[cursor...]))) }
        return result
    }

    private static func trimmed(_ candidate: String) -> String {
        var text = candidate
        while let last = text.last {
            if "?!.,:*_~'\";".contains(last) {
                text.removeLast()
            } else if last == ")",
                text.filter({ $0 == ")" }).count > text.filter({ $0 == "(" }).count
            {
                text.removeLast()
            } else {
                break
            }
        }
        return text
    }

    private static func destination(_ found: String) -> String {
        if found.hasPrefix("http://") || found.hasPrefix("https://") { return found }
        if found.hasPrefix("www.") { return "http://\(found)" }
        return "mailto:\(found)"
    }
}
