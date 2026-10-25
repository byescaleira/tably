import Foundation

enum HTMLMarkdown {
    static func convert(_ html: String, base: URL?) -> String {
        var converter = Converter(base: base)
        converter.run(html)
        return converter.result
    }

    static func escape(_ text: String) -> String {
        guard text.contains(where: escaped.contains) else { return text }
        var result = ""
        for character in text {
            if escaped.contains(character) { result.append("\\") }
            result.append(character)
        }
        return result
    }

    private static let escaped: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", ">", "#"]

    static func plainText(_ html: String) -> String {
        let withoutTags = html.replacing(
            /<script[\s\S]*?<\/script>|<style[\s\S]*?<\/style>/, with: ""
        )
        .replacing(/<[^>]+>/, with: " ")
        return HTMLEntities.decode(withoutTags)
            .replacing(/\s+/, with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct Converter {
    let base: URL?
    var output = ""
    var links: [String?] = []
    var lists: [(ordered: Bool, count: Int)] = []
    var preDepth = 0
    var skipDepth = 0
    var quoteDepth = 0

    init(base: URL?) {
        self.base = base
    }

    var result: String {
        output.replacing(/[ \t]+\n/, with: "\n")
            .replacing(/\n{3,}/, with: "\n\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    mutating func run(_ html: String) {
        var rest = Substring(html)
        while let match = rest.firstMatch(
            of: /<(\/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*)>|<!--[\s\S]*?-->/)
        {
            text(rest[rest.startIndex..<match.range.lowerBound])
            if let name = match.output.2 {
                tag(
                    String(name).lowercased(), closing: match.output.1 == "/",
                    attributes: String(match.output.3 ?? ""))
            }
            rest = rest[match.range.upperBound...]
        }
        text(rest)
    }

    private mutating func text(_ raw: Substring) {
        guard skipDepth == 0, !raw.isEmpty else { return }
        let decoded = HTMLEntities.decode(String(raw))
        if preDepth > 0 {
            output += decoded
            return
        }
        let collapsed = HTMLMarkdown.escape(decoded.replacing(/\s+/, with: " "))
        if output.hasSuffix("\n") || output.isEmpty {
            output += collapsed.drop { $0 == " " }
        } else {
            output += collapsed
        }
    }

    private mutating func tag(_ name: String, closing: Bool, attributes: String) {
        if ["script", "style", "head", "iframe", "noscript"].contains(name) {
            guard closing || !attributes.trimmingCharacters(in: .whitespaces).hasSuffix("/") else {
                return
            }
            skipDepth += closing ? -1 : 1
            skipDepth = max(skipDepth, 0)
            return
        }
        guard skipDepth == 0 else { return }
        switch name {
        case "p", "div", "section", "article", "figure", "header", "footer":
            block()
        case "br":
            output += preDepth > 0 ? "\n" : "\n" + quotePrefix
        case "h1", "h2", "h3", "h4", "h5", "h6":
            block()
            if !closing {
                output += String(repeating: "#", count: Int(name.dropFirst()) ?? 2) + " "
            }
        case "strong", "b":
            output += "**"
        case "em", "i":
            output += "*"
        case "code":
            if preDepth == 0 { output += "`" }
        case "pre":
            if closing {
                if !output.hasSuffix("\n") { output += "\n" }
                output += "```"
                preDepth = max(preDepth - 1, 0)
                block()
            } else {
                block()
                output += "```\n"
                preDepth += 1
            }
        case "blockquote":
            quoteDepth += closing ? -1 : 1
            quoteDepth = max(quoteDepth, 0)
            block()
        case "ul", "ol":
            if closing {
                if !lists.isEmpty { lists.removeLast() }
            } else {
                lists.append((name == "ol", 0))
            }
            block()
        case "li":
            guard !closing else { return }
            output += "\n" + String(repeating: "  ", count: max(lists.count - 1, 0))
            if var list = lists.popLast() {
                list.count += 1
                output += list.ordered ? "\(list.count). " : "- "
                lists.append(list)
            } else {
                output += "- "
            }
        case "a":
            if closing {
                let href = links.popLast() ?? nil
                output += href.map { "](\($0))" } ?? ""
            } else {
                let href = attribute("href", in: attributes).flatMap(resolve)
                links.append(href)
                if href != nil { output += "[" }
            }
        case "img":
            guard let source = attribute("src", in: attributes).flatMap(resolve) else { return }
            let alt = attribute("alt", in: attributes) ?? ""
            block()
            output += "![\(alt)](\(source))"
            block()
        case "hr":
            block()
            output += "---"
            block()
        default:
            break
        }
    }

    private var quotePrefix: String { String(repeating: "> ", count: quoteDepth) }

    private mutating func block() {
        while output.hasSuffix(" ") { output.removeLast() }
        if !output.isEmpty, !output.hasSuffix("\n\n") {
            output += output.hasSuffix("\n") ? "\n" : "\n\n"
        }
        output += quotePrefix
    }

    private func attribute(_ name: String, in attributes: String) -> String? {
        for match in attributes.matches(of: Self.attributePattern)
        where match.output.1.lowercased() == name {
            return HTMLEntities.decode(String(match.output.2 ?? match.output.3 ?? ""))
        }
        return nil
    }

    private static var attributePattern: Regex<(Substring, Substring, Substring?, Substring?)> {
        /([a-zA-Z_:][a-zA-Z0-9_:.-]*)\s*=\s*(?:"([^"]*)"|'([^']*)')/
    }

    private func resolve(_ link: String) -> String? {
        guard !link.isEmpty, !link.lowercased().hasPrefix("javascript:") else { return nil }
        return URL(string: link, relativeTo: base)?.absoluteString ?? link
    }
}

enum HTMLEntities {
    private static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "hellip": "…", "mdash": "—", "ndash": "–", "lsquo": "‘", "rsquo": "’", "ldquo": "“",
        "rdquo": "”", "copy": "©", "reg": "®", "trade": "™", "laquo": "«", "raquo": "»",
    ]

    static func decode(_ text: String) -> String {
        guard text.contains("&") else { return text }
        return text.replacing(/&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);/) { match in
            let body = String(match.output.1)
            if body.hasPrefix("#x") || body.hasPrefix("#X"),
                let value = UInt32(body.dropFirst(2), radix: 16), let scalar = Unicode.Scalar(value)
            {
                return String(Character(scalar))
            }
            if body.hasPrefix("#"), let value = UInt32(body.dropFirst()),
                let scalar = Unicode.Scalar(value)
            {
                return String(Character(scalar))
            }
            return named[body.lowercased()] ?? String(match.output.0)
        }
    }

    static func escape(_ text: String) -> String {
        text.replacing("&", with: "&amp;").replacing("<", with: "&lt;")
            .replacing(">", with: "&gt;").replacing("\"", with: "&quot;")
    }
}
