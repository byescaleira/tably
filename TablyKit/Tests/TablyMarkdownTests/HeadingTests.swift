import TablyMarkdown
import Testing

struct HeadingTests {
    @Test(arguments: [
        ("# Título", heading(1, "Título")), ("###### Seis", heading(6, "Seis")),
        ("## Fechado ##", heading(2, "Fechado")), ("#", heading(1, "")),
        ("### Termina em C#", heading(3, "Termina em C#")), ("   # Recuado", heading(1, "Recuado")),
    ])
    func readsATXHeadings(source: String, expected: MarkdownBlock) {
        #expect(blocks(source) == [expected])
    }

    @Test(arguments: ["#Sem espaço", "####### Sete", "    # Código"])
    func rejectsWhatIsNotAHeading(source: String) {
        #expect(blocks(source).first.map { if case .heading = $0 { true } else { false } } == false)
    }

    @Test func readsSetextHeadings() {
        #expect(
            blocks("Título\n===\n\nSubtítulo\n---") == [
                heading(1, "Título"), heading(2, "Subtítulo"),
            ])
    }

    @Test func joinsParagraphLinesAndSplitsOnBlankLines() {
        #expect(
            blocks("Primeira linha\nsegunda linha\n\nOutro parágrafo") == [
                paragraph("Primeira linha\nsegunda linha"), paragraph("Outro parágrafo"),
            ])
    }

    @Test(arguments: ["***", "---", "___", "- - -", " * * * "])
    func readsThematicBreaks(source: String) {
        #expect(blocks(source) == [.rule])
    }

    @Test func aHeadingInterruptsAParagraph() {
        #expect(
            blocks("Texto\n# Título\nMais") == [
                paragraph("Texto"), heading(1, "Título"), paragraph("Mais"),
            ])
    }

    @Test func normalizesLineEndingsAndTabs() {
        #expect(blocks("Um\r\nDois\rTrês") == [paragraph("Um\nDois\nTrês")])
        #expect(blocks("\tcódigo") == [.code(language: nil, text: "código")])
    }
}
