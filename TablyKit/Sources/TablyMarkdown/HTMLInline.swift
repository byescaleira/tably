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

    static let dropped: Set<String> = [
        "script", "style", "iframe", "textarea", "noscript", "template",
    ]

    static func resolve(_ pieces: [InlinePiece], patterns: Patterns) -> [MarkdownInline] {
        let tags = pieces.map { piece -> Tag? in
            if case .html(let raw) = piece { tag(raw, patterns: patterns) } else { nil }
        }
        let partners = partners(of: tags)
        return build(pieces, tags: tags, partners: partners, range: pieces.indices, depth: 0)
    }

    static func tag(_ raw: String, patterns: Patterns) -> Tag? {
        guard
            let match = raw.wholeMatch(
                of: patterns.htmlTag)
        else { return nil }
        var attributes: [String: String] = [:]
        for attribute in String(match.output.3).matches(
            of: patterns.htmlAttribute)
        {
            let value = attribute.output.2 ?? attribute.output.3 ?? attribute.output.4 ?? ""
            attributes[String(attribute.output.1).lowercased()] = HTMLEntities.unescape(
                String(value), patterns: patterns)
        }
        return Tag(
            name: String(match.output.2).lowercased(), isClosing: !match.output.1.isEmpty,
            attributes: attributes)
    }

    private static func partners(of tags: [Tag?]) -> [Int: Int] {
        var open: [String: [Int]] = [:]
        var partners: [Int: Int] = [:]
        for (index, tag) in tags.enumerated() {
            guard let tag, paired.contains(tag.name) || dropped.contains(tag.name) else { continue }
            if !tag.isClosing {
                open[tag.name, default: []].append(index)
            } else if let start = open[tag.name]?.popLast() {
                partners[start] = index
            }
        }
        return partners
    }

    private static func build(
        _ pieces: [InlinePiece], tags: [Tag?], partners: [Int: Int], range: Range<Int>, depth: Int
    ) -> [MarkdownInline] {
        var result: [InlinePiece] = []
        var index = range.lowerBound
        while index < range.upperBound {
            guard let tag = tags[index], !tag.isClosing else {
                if case .html = pieces[index] {
                } else {
                    result.append(pieces[index])
                }
                index += 1
                continue
            }
            if let void = voidNode(tag) {
                result.append(.node(void))
                index += 1
            } else if let end = partners[index], end < range.upperBound {
                if !dropped.contains(tag.name) {
                    let inner = (index + 1)..<end
                    let content =
                        depth < ParseContext.maximumDepth
                        ? build(
                            pieces, tags: tags, partners: partners, range: inner, depth: depth + 1)
                        : Emphasis.resolve(
                            visible(pieces, tags: tags, partners: partners, range: inner))
                    result.append(contentsOf: wrap(tag, content).map(InlinePiece.node))
                }
                index = end + 1
            } else if dropped.contains(tag.name) {
                index = range.upperBound
            } else {
                index += 1
            }
        }
        return Emphasis.resolve(result)
    }

    private static func visible(
        _ pieces: [InlinePiece], tags: [Tag?], partners: [Int: Int], range: Range<Int>
    ) -> [InlinePiece] {
        var result: [InlinePiece] = []
        var index = range.lowerBound
        while index < range.upperBound {
            if let tag = tags[index], dropped.contains(tag.name), !tag.isClosing {
                guard let end = partners[index], end < range.upperBound else { break }
                index = end + 1
                continue
            }
            if case .html = pieces[index] {
            } else {
                result.append(pieces[index])
            }
            index += 1
        }
        return result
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
