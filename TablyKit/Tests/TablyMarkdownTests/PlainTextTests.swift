import TablyMarkdown
import Testing

struct PlainTextTests {
    @Test func dropsTheMarkupAndKeepsTheWords() {
        let document = MarkdownParser.parse(
            "> Concordo com **tudo**.\n\nVeja [o guia](https://x.com) e `swift build`.\n\n- um\n- dois"
        )
        #expect(document.plainText == "Concordo com tudo. Veja o guia e swift build. um dois")
    }
}
