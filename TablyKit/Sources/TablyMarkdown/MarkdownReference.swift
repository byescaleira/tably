import Foundation

struct MarkdownReference: Hashable, Sendable {
    let destination: String
    let title: String?

    static func normalize(_ label: String) -> String {
        label.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
    }
}
