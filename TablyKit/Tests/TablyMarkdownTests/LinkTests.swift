import TablyMarkdown
import Testing

struct LinkTests {
    private let home = "https://www.tabnews.com.br"

    @Test func readsAnInlineLinkWithTitle() {
        #expect(
            inlines("[TabNews](https://www.tabnews.com.br \"Site\")") == [
                .link(destination: home, title: "Site", content: [.text("TabNews")])
            ])
    }

    @Test func resolvesReferencesDefinedLater() {
        let source = "[Completo][site], [site][] e [site]\n\n[site]: https://www.tabnews.com.br"
        let link = { (text: String) in
            MarkdownInline.link(destination: home, title: nil, content: [.text(text)])
        }
        #expect(
            inlines(source) == [
                link("Completo"), .text(", "), link("site"), .text(" e "), link("site"),
            ])
    }

    @Test func anUnknownReferenceStaysText() {
        #expect(inlines("[nada] e [isto][x]") == [.text("[nada] e [isto][x]")])
    }

    @Test func readsAngleAutolinksAndEmails() {
        #expect(
            inlines("<https://www.tabnews.com.br> e <contato@tabnews.com.br>") == [
                .link(destination: home, title: nil, content: [.text(home)]), .text(" e "),
                .link(
                    destination: "mailto:contato@tabnews.com.br", title: nil,
                    content: [.text("contato@tabnews.com.br")]),
            ])
    }

    @Test func linksBareAddressesWithoutTrailingPunctuation() {
        #expect(
            inlines("Veja https://www.tabnews.com.br.") == [
                .text("Veja "), .link(destination: home, title: nil, content: [.text(home)]),
                .text("."),
            ])
        #expect(
            inlines("Acesse www.tabnews.com.br") == [
                .text("Acesse "),
                .link(
                    destination: "http://www.tabnews.com.br", title: nil,
                    content: [.text("www.tabnews.com.br")]),
            ])
        #expect(
            inlines("Fale com contato@tabnews.com.br") == [
                .text("Fale com "),
                .link(
                    destination: "mailto:contato@tabnews.com.br", title: nil,
                    content: [.text("contato@tabnews.com.br")]),
            ])
    }

    @Test func keepsBalancedParenthesesInABareAddress() {
        let address = "https://pt.wikipedia.org/wiki/Swift_(linguagem)"
        #expect(
            inlines("(veja \(address))") == [
                .text("(veja "), .link(destination: address, title: nil, content: [.text(address)]),
                .text(")"),
            ])
    }

    @Test func aLinkCannotContainALink() {
        #expect(
            inlines("[a [b](x)](y)") == [
                .text("[a "), .link(destination: "x", title: nil, content: [.text("b")]),
                .text("](y)"),
            ])
    }

    @Test func readsImagesWithTheirAlternativeText() {
        #expect(
            inlines("![logo do *TabNews*](https://x.com/a.png \"Logo\")") == [
                .image(source: "https://x.com/a.png", title: "Logo", alt: "logo do TabNews")
            ])
    }

    @Test func readsEmphasisInsideTheLinkText() {
        #expect(
            inlines("[**forte**](https://x.com)") == [
                .link(
                    destination: "https://x.com", title: nil, content: [.strong([.text("forte")])])
            ])
    }

    @Test func readsDestinationsInAngleBrackets() {
        #expect(
            inlines("[arquivo](<meu arquivo.md>)") == [
                .link(destination: "meu arquivo.md", title: nil, content: [.text("arquivo")])
            ])
    }

    @Test func pointsToKnownFootnotesOnly() {
        #expect(
            inlines("nota[^1] e[^x]\n\n[^1]: Nota") == [
                .text("nota"), .footnoteReference("1"), .text(" e[^x]"),
            ])
    }
}
