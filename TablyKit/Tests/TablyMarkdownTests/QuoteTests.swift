import TablyMarkdown
import Testing

struct QuoteTests {
    @Test func readsAQuoteWithItsBlocks() {
        #expect(
            blocks("> # Citação\n> com texto") == [
                .quote([heading(1, "Citação"), paragraph("com texto")])
            ])
    }

    @Test func nestsQuotes() {
        #expect(
            blocks("> fora\n>> dentro") == [
                .quote([paragraph("fora"), .quote([paragraph("dentro")])])
            ])
    }

    @Test func continuesAQuotedParagraphLazily() {
        #expect(blocks("> começa\ncontinua") == [.quote([paragraph("começa\ncontinua")])])
    }

    @Test func aBlankLineEndsTheQuote() {
        #expect(blocks("> citação\n\nfora") == [.quote([paragraph("citação")]), paragraph("fora")])
    }

    @Test func aBlankQuotedLineSplitsParagraphsInside() {
        #expect(blocks("> um\n>\n> dois") == [.quote([paragraph("um"), paragraph("dois")])])
    }
}
