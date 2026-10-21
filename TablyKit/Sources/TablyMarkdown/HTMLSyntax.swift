import Foundation

enum HTMLSyntax {
    static let blockTags: Set<String> = [
        "address", "article", "aside", "blockquote", "body", "caption", "center", "col", "colgroup",
        "dd", "details", "dialog", "dir", "div", "dl", "dt", "fieldset", "figcaption", "figure",
        "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header", "hr", "iframe", "legend",
        "li", "main", "menu", "nav", "noscript", "ol", "p", "pre", "script", "section", "style",
        "summary", "table", "tbody", "td", "template", "textarea", "tfoot", "th", "thead", "tr",
        "ul",
    ]

    static func droppedTag(_ line: String) -> String? {
        let rest = line.withoutIndentation.lowercased()
        return HTMLInline.dropped.first { name in
            rest.hasPrefix("<\(name)")
                && [nil, " ", ">", "/"].contains(rest.dropFirst(name.count + 1).first)
        }
    }

    static func startsBlock(_ line: String, interrupting: Bool) -> Bool {
        guard line.indentation <= 3 else { return false }
        let rest = line.withoutIndentation
        guard rest.hasPrefix("<") else { return false }
        if rest.hasPrefix("<!--") { return true }
        let afterBracket = rest.dropFirst()
        let name = (afterBracket.hasPrefix("/") ? afterBracket.dropFirst() : afterBracket)
        let tag = name.prefix { $0.isLetter || $0.isNumber || $0 == "-" }
        guard let first = tag.first, first.isLetter else { return false }
        let next = name.dropFirst(tag.count).first
        guard next == nil || next == " " || next == ">" || next == "/" else { return false }
        if blockTags.contains(tag.lowercased()) { return true }
        return !interrupting && rest.trimmedSpaces.hasSuffix(">")
            && rest.filter({ $0 == "<" }).count == 1
    }
}
