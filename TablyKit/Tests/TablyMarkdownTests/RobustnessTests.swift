import Foundation
import TablyMarkdown
import Testing

struct RobustnessTests {
    private func text(_ blocks: [MarkdownBlock]) -> String {
        blocks.map { block in
            switch block {
            case .paragraph(let content), .heading(_, let content):
                content.map(\.plainText).joined()
            case .quote(let inner): text(inner)
            case .details(let summary, let inner):
                summary.map(\.plainText).joined() + text(inner)
            case .code(_, let code): code
            default: ""
            }
        }
        .joined(separator: "\n")
    }

    private func nesting(_ inlines: [MarkdownInline]) -> Int {
        inlines.map { inline in
            switch inline {
            case .emphasis(let content), .strong(let content), .strikethrough(let content),
                .raised(let content), .lowered(let content), .highlight(let content),
                .link(_, _, let content):
                1 + nesting(content)
            default: 0
            }
        }
        .max() ?? 0
    }

    private func quickly(_ source: String) -> Duration {
        ContinuousClock().measure { _ = MarkdownParser.parse(source) }
    }

    @Test(arguments: ["@objc func a()", "x = 3² + 4²", "@", "²", "@@@ ¹²³ @x"])
    func highlightingAlwaysEndsAndKeepsEveryCharacter(_ code: String) {
        for language in ["swift", "python", "js", "sql", nil] {
            let tokens = CodeHighlighter.tokens(code, language: language)
            #expect(tokens.map(\.text).joined() == code)
        }
    }

    @Test func aDetailsTagWithoutClosingBracketStillEnds() {
        let parsed = blocks("<details\nTexto solto")
        #expect(text(parsed).contains("Texto solto"))
    }

    @Test func aClosingDetailsInsideCodeDoesNotCloseTheCard() {
        let source =
            "<details><summary>Exemplo</summary>\n\n```html\n</details>\n```\n</details>\n\nFora"
        #expect(
            blocks(source) == [
                .details(
                    summary: [.text("Exemplo")],
                    blocks: [.code(language: "html", text: "</details>")]),
                paragraph("Fora"),
            ])
    }

    @Test func deepNestingStopsAtTheLimitAndKeepsTheText() {
        let quotes = String(repeating: "> ", count: 500) + "fundo"
        #expect(text(blocks(quotes)).contains("fundo"))
        let details =
            String(repeating: "<details>\n", count: 200) + "miolo\n"
            + String(repeating: "</details>\n", count: 200)
        #expect(text(blocks(details)).contains("miolo"))
        let tags =
            String(repeating: "<b>", count: 500) + "x" + String(repeating: "</b>", count: 500)
        #expect(text(blocks(tags)).contains("x"))
    }

    @Test func deepEmphasisStopsAtTheLimit() {
        let source = String(repeating: "*a ", count: 3_300) + String(repeating: "a* ", count: 3_300)
        let content = inlines(source)
        #expect(nesting(content) <= 32)
        #expect(content.map(\.plainText).joined().count >= 13_000)
    }

    @Test func emphasisFollowsTheOriginalRunLength() {
        #expect(
            inlines("*a***b*") == [.emphasis([.text("a")]), .text("*"), .emphasis([.text("b")])])
        #expect(inlines("~a~~~~ b~") == [.strikethrough([.text("a~~~~ b")])])
        #expect(blocks("**<span></span>**") == [.paragraph([])])
    }

    @Test func aLongLinkTextStillUsesTheReferenceLabel() {
        let text = String(repeating: "a", count: 1_200)
        #expect(
            inlines("[\(text)][ref]\n\n[ref]: https://x.com") == [
                .link(destination: "https://x.com", title: nil, content: [.text(text)])
            ])
    }

    @Test func aClosingDetailsInsideInlineCodeDoesNotCloseTheCard() {
        let source = "<details>\n<summary>S</summary>\n\nA `</details>` B\n</details>\n\nFora"
        #expect(
            blocks(source) == [
                .details(
                    summary: [.text("S")],
                    blocks: [paragraph(.text("A "), .code("</details>"), .text(" B"))]),
                paragraph("Fora"),
            ])
    }

    @Test func aLongDelimiterRunIsPlainText() {
        let run = String(repeating: "*", count: 100)
        #expect(text(blocks(run + "x" + run)).contains(run))
    }

    @Test func scriptsAndStylesNeverShow() {
        let source =
            "<script>\nalert(1)\n\nmais\n</script>\n\nAntes <style>p { color: red }</style>depois <iframe src=\"x\"></iframe>fim"
        let shown = text(blocks(source))
        #expect(!shown.contains("alert"))
        #expect(!shown.contains("mais"))
        #expect(!shown.contains("color"))
        #expect(shown.contains("Antes"))
        #expect(shown.contains("depois"))
        #expect(shown.contains("fim"))
        #expect(!text(blocks("Oi <script>sem fim")).contains("sem fim"))
        let deep =
            String(repeating: "<b>", count: 40) + "<script>segredo</script>"
            + String(repeating: "</b>", count: 40)
        #expect(!text(blocks(deep)).contains("segredo"))
    }

    @Test func emailsStillLinkWhenThereIsAnAt() {
        #expect(
            inlines("Fale com ola@tably.app hoje").contains {
                if case .link(let destination, _, _) = $0 {
                    destination == "mailto:ola@tably.app"
                } else {
                    false
                }
            })
    }

    @Test(arguments: hostileInputs)
    func pathologicalInputsParseQuickly(_ source: String) {
        #expect(quickly(source) < .seconds(2))
    }
}

private let hostileInputs: [String] = {
    var inputs: [String] = []
    inputs.append(String(repeating: "a@", count: 10_000))
    inputs.append(String(repeating: "<b>", count: 7_000))
    inputs.append(String(repeating: "[", count: 20_000))
    inputs.append(String(repeating: "*_", count: 10_000))
    inputs.append(String(repeating: "`", count: 20_000))
    inputs.append(String(repeating: "<details>", count: 3_000))
    inputs.append(
        String(repeating: "a.", count: 5_000) + "@" + String(repeating: "b.", count: 5_000))
    inputs.append(String(repeating: "*:* ", count: 5_000))
    inputs.append(String(repeating: "<b>:</b>", count: 2_500))
    inputs.append(String(repeating: "[", count: 10_000) + String(repeating: "]", count: 10_000))
    inputs.append(String(repeating: "[^", count: 10_000))
    inputs.append("[^a]\n\n[^a]: nota\n\n" + String(repeating: "[^", count: 10_000))
    inputs.append(String(repeating: "[a](", count: 5_000))
    inputs.append(String(repeating: "[a](b \"", count: 2_800))
    inputs.append("[x]: https://a.com\n\n" + String(repeating: "[a][", count: 5_000))
    inputs.append("<details>\n" + String(repeating: "<summary>", count: 2_000))
    let script: String = "<script>" + String(repeating: "x", count: 100) + "</script>"
    inputs.append(
        String(repeating: "<b>", count: 40) + script + String(repeating: "</b>", count: 40))
    return inputs
}()
