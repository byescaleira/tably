import Foundation

enum HTMLInline {
    struct Tag {
        let name: String
        let isClosing: Bool
        let attributes: [String: String]
    }

    static let paired: Set<String> = [
        "b", "strong", "i", "em", "s", "del", "strike", "code", "kbd", "samp", "tt", "sub", "sup",
        "mark", "a",
    ]

    static func resolve(_ pieces: [InlinePiece]) -> [MarkdownInline] {
        Emphasis.resolve(pair(pieces))
    }

    static func tag(_ raw: String) -> Tag? {
        guard
            let match = raw.wholeMatch(
                of: /<(\/?)([A-Za-z][A-Za-z0-9-]*)((?:\s+[^<>]*?)?)\s*\/?>/)
        else { return nil }
        var attributes: [String: String] = [:]
        for attribute in String(match.output.3).matches(
            of: /([A-Za-z_:][A-Za-z0-9_.:-]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))/)
        {
            let value = attribute.output.2 ?? attribute.output.3 ?? attribute.output.4 ?? ""
            attributes[String(attribute.output.1).lowercased()] = HTMLEntities.unescape(
                String(value))
        }
        return Tag(
            name: String(match.output.2).lowercased(), isClosing: !match.output.1.isEmpty,
            attributes: attributes)
    }

    private static func pair(_ pieces: [InlinePiece]) -> [InlinePiece] {
        var result: [InlinePiece] = []
        var index = 0
        while index < pieces.count {
            guard case .html(let raw) = pieces[index], let open = tag(raw), !open.isClosing else {
                if case .html = pieces[index] {
                    index += 1
                    continue
                }
                result.append(pieces[index])
                index += 1
                continue
            }
            if let void = voidNode(open) {
                result.append(.node(void))
                index += 1
            } else if paired.contains(open.name),
                let end = closing(open.name, in: pieces, after: index)
            {
                let content = resolve(Array(pieces[(index + 1)..<end]))
                result.append(contentsOf: wrap(open, content).map(InlinePiece.node))
                index = end + 1
            } else {
                index += 1
            }
        }
        return result
    }

    private static func closing(_ name: String, in pieces: [InlinePiece], after start: Int) -> Int?
    {
        var depth = 0
        for index in (start + 1)..<pieces.count {
            guard case .html(let raw) = pieces[index], let candidate = tag(raw),
                candidate.name == name
            else { continue }
            if !candidate.isClosing {
                depth += 1
            } else if depth == 0 {
                return index
            } else {
                depth -= 1
            }
        }
        return nil
    }

    private static func voidNode(_ tag: Tag) -> MarkdownInline? {
        switch tag.name {
        case "br": .lineBreak
        case "img":
            tag.attributes["src"].map {
                .image(source: $0, title: tag.attributes["title"], alt: tag.attributes["alt"] ?? "")
            }
        default: nil
        }
    }

    private static func wrap(_ tag: Tag, _ content: [MarkdownInline]) -> [MarkdownInline] {
        let text = content.map(\.plainText).joined()
        switch tag.name {
        case "b", "strong": return [.strong(content)]
        case "i", "em": return [.emphasis(content)]
        case "s", "del", "strike": return [.strikethrough(content)]
        case "code", "samp", "tt": return [.code(text)]
        case "kbd": return [.keyboard(text)]
        case "sub": return [.lowered(content)]
        case "sup": return [.raised(content)]
        case "mark": return [.highlight(content)]
        default:
            guard let destination = tag.attributes["href"] else { return content }
            return [
                .link(destination: destination, title: tag.attributes["title"], content: content)
            ]
        }
    }
}
