import Foundation

public indirect enum MarkdownBlock: Hashable, Sendable {
    case heading(level: Int, content: [MarkdownInline])
    case paragraph([MarkdownInline])
    case quote([MarkdownBlock])
    case list(MarkdownList)
    case code(language: String?, text: String)
    case math(String)
    case table(MarkdownTable)
    case rule
    case html(String)
    case details(summary: [MarkdownInline], blocks: [MarkdownBlock])
}
