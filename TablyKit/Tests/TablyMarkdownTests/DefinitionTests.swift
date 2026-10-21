import TablyMarkdown
import Testing

struct DefinitionTests {
    @Test func keepsHTMLBlocksAsTheyAreUntilABlankLine() {
        #expect(
            blocks("<details>\n<summary>Mais</summary>\nTexto\n</details>\n\nFora") == [
                .html("<details>\n<summary>Mais</summary>\nTexto\n</details>"), paragraph("Fora"),
            ])
    }

    @Test func anInlineTagStartsAParagraph() {
        #expect(
            blocks("<kbd>Ctrl</kbd> + C copia") == [
                paragraph(.keyboard("Ctrl"), .text(" + C copia"))
            ])
    }

    @Test func linkDefinitionsLeaveTheText() {
        #expect(
            blocks("[tabnews]: https://www.tabnews.com.br \"Site\"\n\nTexto") == [
                paragraph("Texto")
            ])
    }

    @Test func collectsFootnotesInOrder() {
        let document = MarkdownParser.parse(
            "Texto[^1].\n\n[^1]: Primeira nota\n    continua\n\n[^b]: Segunda")
        #expect(document.blocks == [paragraph(.text("Texto"), .footnoteReference("1"), .text("."))])
        #expect(
            document.footnotes == [
                MarkdownFootnote(label: "1", blocks: [paragraph("Primeira nota\ncontinua")]),
                MarkdownFootnote(label: "b", blocks: [paragraph("Segunda")]),
            ])
    }

    @Test func anEmptyDocumentHasNoBlocks() {
        #expect(blocks("") == [])
        #expect(blocks("\n  \n\t\n") == [])
    }

    @Test func parsesAPostShapedLikeTabNews() {
        let source = """
            ## Introdução

            Neste post eu mostro **como** fiz.
            Linha seguinte.

            > Dica: leia até o fim.

            1. Instale
            2. Rode:
               ```bash
               swift run
               ```

            ---

            | Item | Valor |
            |------|------:|
            | A    | 1     |
            """
        let result = blocks(source)
        #expect(result.count == 6)
        #expect(result[0] == heading(2, "Introdução"))
        #expect(
            result[1]
                == paragraph(
                    .text("Neste post eu mostro "), .strong([.text("como")]), .text(" fiz."),
                    .lineBreak,
                    .text("Linha seguinte.")))
        #expect(result[4] == .rule)
        guard case .list(let list) = result[3] else {
            Issue.record("Expected a list, got \(result[3])")
            return
        }
        #expect(list.items.last?.blocks.last == .code(language: "bash", text: "swift run"))
    }

    @Test func aTagAloneOnItsLineIsAnHTMLBlock() {
        #expect(
            blocks("<img src=\"https://x.com/a.png\" alt=\"logo\">") == [
                .html("<img src=\"https://x.com/a.png\" alt=\"logo\">")
            ])
    }
}
