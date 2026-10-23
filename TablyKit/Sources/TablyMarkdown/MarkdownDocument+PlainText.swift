import Foundation

extension MarkdownDocument {
    public var plainText: String {
        blocks.map(\.plainText).filter { !$0.isEmpty }.joined(separator: " ")
    }
}

extension MarkdownBlock {
    public var plainText: String {
        switch self {
        case .heading(_, let content), .paragraph(let content):
            content.map(\.plainText).joined().replacingOccurrences(of: "\n", with: " ")
        case .quote(let blocks), .details(_, let blocks):
            blocks.map(\.plainText).filter { !$0.isEmpty }.joined(separator: " ")
        case .list(let list):
            list.items.flatMap(\.blocks).map(\.plainText).filter { !$0.isEmpty }
                .joined(separator: " ")
        case .code(_, let text), .math(let text):
            text.replacingOccurrences(of: "\n", with: " ")
        case .table(let table):
            (table.header + table.rows.flatMap(\.self)).map { $0.map(\.plainText).joined() }
                .joined(separator: " ")
        case .rule, .html:
            ""
        }
    }
}
