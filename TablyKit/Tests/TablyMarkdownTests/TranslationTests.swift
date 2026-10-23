import TablyMarkdown
import Testing

struct TranslationTests {
    @Test func onlyTheWordsPeopleWroteAreTranslated() {
        let document = MarkdownParser.parse(
            "# Como eu uso\n\nRode `swift build` e veja [o guia](https://x.com).\n\n```swift\nlet a = 1\n```\n\n| Nome | Uso |\n| --- | --- |\n| Tably | 42 |"
        )
        #expect(
            document.translatableTexts == [
                "Como eu uso", "Rode", "e veja", "o guia", "Nome", "Uso", "Tably",
            ])
    }

    @Test func emphasisJoinsTheSentenceAroundIt() {
        let document = MarkdownParser.parse("Isso é **muito** importante.")
        #expect(document.translatableTexts == ["Isso é muito importante."])
    }

    @Test func theTranslationKeepsTheStructure() {
        let document = MarkdownParser.parse(
            "## Título\n\n- Rode `make` agora\n\n> Veja [aqui](https://x.com)\n\n```\ncódigo\n```"
        )
        let translated = document.translated(document.translatableTexts.map { $0.uppercased() })
        #expect(
            translated.blocks == [
                .heading(level: 2, content: [.text("TÍTULO")]),
                .list(
                    MarkdownList(
                        ordered: false,
                        items: [
                            item(.paragraph([.text("RODE "), .code("make"), .text(" AGORA")]))
                        ])),
                .quote([
                    .paragraph([
                        .text("VEJA "),
                        .link(destination: "https://x.com", title: nil, content: [.text("AQUI")]),
                    ])
                ]),
                .code(language: nil, text: "código"),
            ])
    }

    @Test func missingTranslationsKeepTheOriginal() {
        let document = MarkdownParser.parse("Um\n\nDois")
        #expect(document.translated(["One"]).translatableTexts == ["One", "Dois"])
    }
}
