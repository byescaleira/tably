import TablyMarkdown
import Testing

struct EmphasisTests {
    @Test(arguments: [
        ("*ênfase*", [MarkdownInline.emphasis([.text("ênfase")])]),
        ("_ênfase_", [.emphasis([.text("ênfase")])]),
        ("**forte**", [.strong([.text("forte")])]),
        ("__forte__", [.strong([.text("forte")])]),
        ("***os dois***", [.emphasis([.strong([.text("os dois")])])]),
        ("~~riscado~~", [.strikethrough([.text("riscado")])]),
        ("~riscado~", [.strikethrough([.text("riscado")])]),
    ])
    func readsEmphasisStrongAndStrikethrough(source: String, expected: [MarkdownInline]) {
        #expect(inlines(source) == expected)
    }

    @Test func nestsEmphasisInsideStrong() {
        #expect(
            inlines("**forte *e itálico***") == [
                .strong([.text("forte "), .emphasis([.text("e itálico")])])
            ])
    }

    @Test(arguments: ["snake_case_word", "a * b * c", "**sem fim", "2 * 3 = 6", "a ~~~não~~~ b"])
    func leavesLoneDelimitersAsText(source: String) {
        #expect(inlines(source) == [.text(source)])
    }

    @Test func mixesTextAndEmphasis() {
        #expect(
            inlines("um *dois* três") == [.text("um "), .emphasis([.text("dois")]), .text(" três")])
    }
}
