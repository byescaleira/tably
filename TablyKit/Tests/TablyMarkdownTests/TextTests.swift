import TablyMarkdown
import Testing

struct TextTests {
    @Test func everyLineBreakIsABreak() {
        #expect(
            inlines("linha um  \nlinha dois\nlinha três")
                == lines("linha um\nlinha dois\nlinha três"))
    }

    @Test func unescapesPunctuation() {
        #expect(inlines("\\*não é ênfase\\* e \\\\") == [.text("*não é ênfase* e \\")])
    }

    @Test func decodesEntities() {
        #expect(
            inlines("&amp; &lt;b&gt; &#169; &#x1F680; &naoexiste;") == [
                .text("& <b> © 🚀 &naoexiste;")
            ])
    }

    @Test func turnsShortcodesIntoEmoji() {
        #expect(
            inlines("Lançou :rocket: hoje :tada: :naoexiste:") == [
                .text("Lançou 🚀 hoje 🎉 :naoexiste:")
            ])
        #expect(inlines("`:rocket:`") == [.code(":rocket:")])
    }

    @Test func readsSimpleHTMLTags() {
        #expect(
            inlines("H<sub>2</sub>O e x<sup>2</sup>") == [
                .text("H"), .lowered([.text("2")]), .text("O e x"), .raised([.text("2")]),
            ])
        #expect(
            inlines("<b>forte</b>, <i>itálico</i>, <del>riscado</del> e <mark>marcado</mark>") == [
                .strong([.text("forte")]), .text(", "), .emphasis([.text("itálico")]), .text(", "),
                .strikethrough([.text("riscado")]), .text(" e "), .highlight([.text("marcado")]),
            ])
    }

    @Test func readsVoidTagsAndLinks() {
        #expect(inlines("linha<br>outra") == [.text("linha"), .lineBreak, .text("outra")])
        #expect(
            inlines("logo: <img src=\"https://x.com/a.png\" alt=\"logo\">") == [
                .text("logo: "), .image(source: "https://x.com/a.png", title: nil, alt: "logo"),
            ])
        #expect(
            inlines("<a href=\"https://x.com\">site</a>") == [
                .link(destination: "https://x.com", title: nil, content: [.text("site")])
            ])
    }

    @Test func dropsUnknownTagsAndKeepsTheirText() {
        #expect(
            inlines("<span class=\"x\">texto</span> solto <!-- nota -->") == [.text("texto solto ")]
        )
    }

    @Test func aLessThanSignIsText() {
        #expect(inlines("se a < b então") == [.text("se a < b então")])
    }

    @Test func plainTextJoinsEverything() {
        let content = inlines("**Olá** [mundo](https://x.com) `código`")
        #expect(content.map(\.plainText).joined() == "Olá mundo código")
    }
}
