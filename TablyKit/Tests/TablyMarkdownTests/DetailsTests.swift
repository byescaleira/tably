import Foundation
import TablyMarkdown
import Testing

struct DetailsTests {
    @Test func readsTheSummaryAndTheMarkdownInside() {
        let source =
            "<details>\n<summary>Ver <b>mais</b></summary>\n\nTexto **forte**.\n\n- item\n</details>\n\nFora"
        #expect(
            blocks(source) == [
                .details(
                    summary: [.text("Ver "), .strong([.text("mais")])],
                    blocks: [
                        paragraph(.text("Texto "), .strong([.text("forte")]), .text(".")),
                        .list(MarkdownList(ordered: false, items: [item(paragraph("item"))])),
                    ]),
                paragraph("Fora"),
            ])
    }

    @Test func nestsDetails() {
        let source =
            "<details><summary>Fora</summary>\n\n<details><summary>Dentro</summary>\n\nOi\n</details>\n</details>"
        #expect(
            blocks(source) == [
                .details(
                    summary: [.text("Fora")],
                    blocks: [.details(summary: [.text("Dentro")], blocks: [paragraph("Oi")])])
            ])
    }

    @Test func aDetailsWithoutSummaryHasAnEmptyTitle() {
        #expect(
            blocks("<details>\nSó o conteúdo\n</details>") == [
                .details(summary: [], blocks: [paragraph("Só o conteúdo")])
            ])
    }

    @Test func otherHTMLBlocksBecomeTheirContent() {
        #expect(
            blocks("<img src=\"https://x.com/a.png\" alt=\"logo\">") == [
                paragraph(.image(source: "https://x.com/a.png", title: nil, alt: "logo"))
            ])
        #expect(
            blocks("<div align=\"center\">\nTexto centralizado\n</div>") == [
                paragraph("Texto centralizado")
            ])
        #expect(blocks("<!-- rascunho -->\n\nTexto") == [paragraph("Texto")])
    }

    @Test func parsesALongPostQuickly() {
        let section =
            "## Seção\n\nTexto com **negrito**, `código` e [link](https://x.com).\n\n- item\n- outro\n\n```swift\nlet x = 1\n```\n\n"
        let source = String(repeating: section, count: 20_000 / section.count + 1)
        let clock = ContinuousClock()
        let elapsed = clock.measure { _ = MarkdownParser.parse(source) }
        #expect(source.count >= 20_000)
        #expect(elapsed < .seconds(2))
    }
}
