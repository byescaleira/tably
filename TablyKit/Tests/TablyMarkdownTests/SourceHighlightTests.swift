import Foundation
import TablyMarkdown
import Testing

struct SourceHighlightTests {
    private func pieces(_ text: String) -> [(MarkdownSpan.Kind, String)] {
        let bytes = Array(text.utf8)
        return MarkdownHighlighter.spans(in: text).map { span in
            (span.kind, String(decoding: bytes[span.range], as: UTF8.self))
        }
    }

    private func has(_ text: String, _ kind: MarkdownSpan.Kind, _ value: String) -> Bool {
        pieces(text).contains { $0.0 == kind && $0.1 == value }
    }

    @Test func headingsKeepTheirMarksAndLevel() {
        let text = "## Como aprendi Swift"
        #expect(has(text, .heading(2), text))
        #expect(has(text, .marker, "## "))
        #expect(!has("#hashtag", .heading(1), "#hashtag"))
    }

    @Test func emphasisStrongAndStrikeAreFoundInsideALine() {
        let text = "Um **forte**, um *leve*, um _outro_ e ~~velho~~."
        #expect(has(text, .strong, "forte"))
        #expect(has(text, .emphasis, "leve"))
        #expect(has(text, .emphasis, "outro"))
        #expect(has(text, .strikethrough, "velho"))
        #expect(pieces(text).filter { $0.0 == .marker }.count == 8)
    }

    @Test func underscoresInsideWordsAreText() {
        #expect(pieces("snake_case_name").isEmpty)
    }

    @Test func codeHidesTheMarkdownInsideIt() {
        let text = "Use `**não negrito**` aqui"
        #expect(has(text, .code, "**não negrito**"))
        #expect(!pieces(text).contains { $0.0 == .strong })
    }

    @Test func linksSplitTextAndAddress() {
        let text = "Veja [o site](https://www.tabnews.com.br) e https://github.com hoje"
        #expect(has(text, .link, "o site"))
        #expect(has(text, .address, "https://www.tabnews.com.br"))
        #expect(has(text, .address, "https://github.com"))
        #expect(has("![logo](https://a.b/c.png)", .marker, "!["))
    }

    @Test func quotesAndListsMarkTheirSymbols() {
        #expect(has("> Citação", .quote, "> Citação"))
        #expect(has("> Citação", .marker, "> "))
        #expect(has("- item", .marker, "- "))
        #expect(has("12. item", .marker, "12. "))
        #expect(has("- [x] feito", .marker, "[x]"))
        #expect(has("---", .marker, "---"))
    }

    @Test func fencedCodeIsOneBlockWithColors() {
        let text = "Antes\n```python\nimport os # um\n```\nDepois **forte**"
        #expect(has(text, .codeBlock, "import os # um"))
        #expect(has(text, .marker, "```python"))
        #expect(has(text, .codeToken(.keyword), "import"))
        #expect(has(text, .codeToken(.comment), "# um"))
        #expect(has(text, .strong, "forte"))
        #expect(!has("```\n**dentro**\n```", .strong, "dentro"))
    }

    @Test func offsetsAreInUTF8AcrossAccentsAndWindowsLineBreaks() {
        let text = "Ação é\r\n**negrito**"
        #expect(has(text, .strong, "negrito"))
    }

    @Test func hostileTextEndsQuickly() {
        let inputs = [
            String(repeating: "[", count: 20_000),
            String(repeating: "*a ", count: 6_000),
            String(repeating: "`a``", count: 5_000),
            String(repeating: "_", count: 20_000),
        ]
        let clock = ContinuousClock()
        for input in inputs {
            let elapsed = clock.measure { _ = MarkdownHighlighter.spans(in: input) }
            #expect(elapsed < .seconds(2))
        }
    }
}
