import TablyMarkdown
import Testing

struct TableTests {
    private func cells(_ texts: String...) -> [[MarkdownInline]] {
        texts.map { $0.isEmpty ? [] : [.text($0)] }
    }

    @Test func readsAlignmentsHeaderAndRows() {
        let source =
            "| Linguagem | Ano | Nota |\n| :-- | :-: | --: |\n| Swift | 2014 | 10 |\n| Go | 2009 | 9 |"
        #expect(
            blocks(source) == [
                .table(
                    MarkdownTable(
                        alignments: [.leading, .center, .trailing],
                        header: cells("Linguagem", "Ano", "Nota"),
                        rows: [cells("Swift", "2014", "10"), cells("Go", "2009", "9")]))
            ])
    }

    @Test func padsShortRowsAndCutsLongOnes() {
        let source = "a | b\n--- | ---\num\num | dois | três"
        #expect(
            blocks(source) == [
                .table(
                    MarkdownTable(
                        alignments: [.none, .none], header: cells("a", "b"),
                        rows: [cells("um", ""), cells("um", "dois")]))
            ])
    }

    @Test func keepsEscapedPipesAndPipesInCode() {
        let source = "| a | b |\n|---|---|\n| `x | y` | c \\| d |"
        #expect(
            blocks(source) == [
                .table(
                    MarkdownTable(
                        alignments: [.none, .none], header: cells("a", "b"),
                        rows: [[[.code("x | y")], [.text("c | d")]]]))
            ])
    }

    @Test func aParagraphBeforeTheHeaderStaysAParagraph() {
        let source = "Veja:\n| a | b |\n|---|---|\n| 1 | 2 |\n\nFim"
        #expect(
            blocks(source) == [
                paragraph("Veja:"),
                .table(
                    MarkdownTable(
                        alignments: [.none, .none], header: cells("a", "b"), rows: [cells("1", "2")]
                    )),
                paragraph("Fim"),
            ])
    }

    @Test func aMismatchedDelimiterIsNotATable() {
        #expect(blocks("| a | b |\n| --- |") == [paragraph("| a | b |\n| --- |")])
    }
}
