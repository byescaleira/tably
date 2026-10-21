import TablyMarkdown
import Testing

struct ListTests {
    @Test func readsATightBulletList() {
        #expect(
            blocks("- um\n- dois") == [
                .list(
                    MarkdownList(
                        ordered: false, items: [item(paragraph("um")), item(paragraph("dois"))]))
            ])
    }

    @Test func readsAnOrderedListWithItsStart() {
        #expect(
            blocks("3. três\n4. quatro") == [
                .list(
                    MarkdownList(
                        ordered: true, start: 3,
                        items: [item(paragraph("três")), item(paragraph("quatro"))]))
            ])
    }

    @Test func blankLinesBetweenItemsMakeItLoose() {
        #expect(
            blocks("- um\n\n- dois") == [
                .list(
                    MarkdownList(
                        ordered: false, isTight: false,
                        items: [item(paragraph("um")), item(paragraph("dois"))]))
            ])
    }

    @Test func nestsListsByIndentation() {
        let nested = MarkdownBlock.list(
            MarkdownList(ordered: false, items: [item(paragraph("filho"))]))
        #expect(
            blocks("- pai\n  - filho\n- tio") == [
                .list(
                    MarkdownList(
                        ordered: false,
                        items: [item(paragraph("pai"), nested), item(paragraph("tio"))]))
            ])
    }

    @Test func readsTasks() {
        #expect(
            blocks("- [ ] fazer\n- [x] feito\n- [X] também") == [
                .list(
                    MarkdownList(
                        ordered: false,
                        items: [
                            item(paragraph("fazer"), task: .open),
                            item(paragraph("feito"), task: .done),
                            item(paragraph("também"), task: .done),
                        ]))
            ])
    }

    @Test func aDifferentMarkerStartsAnotherList() {
        #expect(
            blocks("- um\n+ dois") == [
                .list(MarkdownList(ordered: false, items: [item(paragraph("um"))])),
                .list(MarkdownList(ordered: false, items: [item(paragraph("dois"))])),
            ])
    }

    @Test func keepsCodeInsideAnItem() {
        #expect(
            blocks("1. passo\n\n   ```sh\n   make\n   ```") == [
                .list(
                    MarkdownList(
                        ordered: true, isTight: false,
                        items: [item(paragraph("passo"), .code(language: "sh", text: "make"))]))
            ])
    }

    @Test func onlyOneCanInterruptAParagraph() {
        #expect(blocks("Em 2026\n2. não é lista") == [paragraph("Em 2026\n2. não é lista")])
        #expect(
            blocks("Itens:\n1. primeiro") == [
                paragraph("Itens:"),
                .list(MarkdownList(ordered: true, items: [item(paragraph("primeiro"))])),
            ])
    }

    @Test func aRuleIsNotAListItem() {
        #expect(
            blocks("- um\n* * *") == [
                .list(MarkdownList(ordered: false, items: [item(paragraph("um"))])), .rule,
            ])
    }
}
