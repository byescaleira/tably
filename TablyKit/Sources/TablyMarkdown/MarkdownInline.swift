import Foundation

public indirect enum MarkdownInline: Hashable, Sendable {
    case text(String)
    case emphasis([MarkdownInline])
    case strong([MarkdownInline])
    case strikethrough([MarkdownInline])
    case code(String)
    case link(destination: String, title: String?, content: [MarkdownInline])
    case image(source: String, title: String?, alt: String)
    case lineBreak
    case footnoteReference(String)
    case math(String)
    case raised([MarkdownInline])
    case lowered([MarkdownInline])
    case highlight([MarkdownInline])
    case keyboard(String)

    public var plainText: String {
        switch self {
        case .text(let text), .code(let text), .math(let text), .keyboard(let text): text
        case .emphasis(let content), .strong(let content), .strikethrough(let content),
            .raised(let content), .lowered(let content), .highlight(let content):
            content.map(\.plainText).joined()
        case .link(_, _, let content): content.map(\.plainText).joined()
        case .image(_, _, let alt): alt
        case .lineBreak: "\n"
        case .footnoteReference(let label): "[\(label)]"
        }
    }
}
