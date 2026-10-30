import SwiftUI
import TablyDesignSystem
import TablyMarkdown

public enum MarkdownText {
    public static let openableSchemes: Set<String> = ["http", "https", "mailto"]

    public static func attributed(
        _ inlines: [MarkdownInline], style: Font.TextStyle = .body, bold: Bool = false,
        footnotes: [String: Int] = [:]
    ) -> AttributedString {
        var result = AttributedString()
        let run = Run(style: style, bold: bold)
        append(inlines, to: &result, run: run, footnotes: footnotes)
        return result
    }

    public static func url(_ destination: String) -> URL? {
        guard let url = URL(string: destination), let scheme = url.scheme?.lowercased(),
            openableSchemes.contains(scheme)
        else { return nil }
        return url
    }

    public enum CodeTitle: Equatable, Sendable {
        case diagram
        case language(String)
    }

    public static func codeTitle(_ language: String?) -> CodeTitle? {
        guard let language, !language.isEmpty else { return nil }
        return language.lowercased() == "mermaid" ? .diagram : .language(language)
    }

    public static func imageURL(_ source: String) -> URL? {
        guard let url = URL(string: source), let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https"
        else { return nil }
        return url
    }

    public static func headerLabel(_ header: [[MarkdownInline]]) -> String {
        header.map { $0.map(\.plainText).joined() }.joined(separator: ", ")
    }

    public static func rowLabel(header: [[MarkdownInline]], row: [[MarkdownInline]]) -> String {
        row.enumerated().map { column, cell in
            let value = cell.map(\.plainText).joined()
            let title =
                header.indices.contains(column) ? header[column].map(\.plainText).joined() : ""
            return title.isEmpty ? value : "\(title): \(value)"
        }
        .joined(separator: ", ")
    }

    public static func highlighted(_ code: String, language: String?) -> AttributedString {
        var result = AttributedString()
        for token in CodeHighlighter.tokens(code, language: language) {
            var piece = AttributedString(token.text)
            piece.foregroundColor = token.kind.color
            result += piece
        }
        return result
    }

    public static func isImageOnly(_ inlines: [MarkdownInline]) -> Bool {
        inlines.contains { if case .image = $0 { true } else { false } }
            && inlines.allSatisfy {
                switch $0 {
                case .image, .lineBreak: true
                case .text(let text): text.allSatisfy(\.isWhitespace)
                default: false
                }
            }
    }

    private struct Run {
        var style: Font.TextStyle
        var bold: Bool
        var italic = false
        var monospaced = false
        var attributes = AttributeContainer()

        var font: Font {
            let weight: Font.Weight = bold ? .bold : .regular
            if monospaced { return .system(style, weight: weight).monospaced() }
            if italic { return .system(style, design: .default, weight: weight).italic() }
            if style.isTitle { return .emphasis(style, weight: weight) }
            return .system(style, weight: weight)
        }
    }

    private static func append(
        _ inlines: [MarkdownInline], to result: inout AttributedString, run: Run,
        footnotes: [String: Int]
    ) {
        for inline in inlines {
            append(inline, to: &result, run: run, footnotes: footnotes)
        }
    }

    private static func append(
        _ inline: MarkdownInline, to result: inout AttributedString, run: Run,
        footnotes: [String: Int]
    ) {
        var inner = run
        switch inline {
        case .text(let text): result += piece(text, run)
        case .lineBreak: result += piece("\n", run)
        case .math(let text):
            inner.monospaced = true
            result += piece(text, inner)
        case .code(let text), .keyboard(let text):
            inner.monospaced = true
            inner.attributes.backgroundColor = .subtleFill
            result += piece(text, inner)
        case .emphasis(let content):
            inner.italic = true
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .strong(let content):
            inner.bold = true
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .strikethrough(let content):
            inner.attributes.strikethroughStyle = .single
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .highlight(let content):
            inner.attributes.backgroundColor = Color.warning.opacity(.opacityTint)
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .raised(let content), .lowered(let content):
            if case .raised = inline {
                inner = shifted(run, by: .space2XS)
            } else {
                inner = shifted(run, by: -.space2XS)
            }
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .link(let destination, _, let content):
            inner.attributes.link = url(destination)
            append(content, to: &result, run: inner, footnotes: footnotes)
        case .image(_, _, let alt):
            inner.italic = true
            result += piece(alt, inner)
        case .footnoteReference(let label):
            result += piece(
                "[\(footnotes[label].map(String.init) ?? label)]", shifted(run, by: .space2XS))
        }
    }

    private static func piece(_ text: String, _ run: Run) -> AttributedString {
        var piece = AttributedString(text)
        piece.mergeAttributes(run.attributes)
        piece.font = run.font
        return piece
    }

    private static func shifted(_ run: Run, by offset: CGFloat) -> Run {
        var run = run
        run.style = .caption
        run.attributes.baselineOffset = offset
        return run
    }
}
