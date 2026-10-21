import FeatureCore
import Foundation
import SwiftUI
import TablyMarkdown
import Testing

struct MarkdownTextTests {
    private func runs(_ source: String) -> AttributedString {
        guard case .paragraph(let content) = MarkdownParser.parse(source).blocks.first else {
            return AttributedString()
        }
        return MarkdownText.attributed(content)
    }

    @Test func keepsTheTextAndBreaks() {
        #expect(String(runs("um **dois**\ntrês").characters) == "um dois\ntrês")
    }

    @Test func givesItalicBoldAndCodeTheirOwnFont() {
        let text = runs("*a* **b** `c` d")
        let fonts = text.runs.map(\.font)
        #expect(fonts.count == 6)
        #expect(Set(fonts.compactMap(\.self)).count == 4)
        #expect(text.runs.filter { $0.backgroundColor != nil }.count == 1)
        #expect(String(text.characters) == "a b c d")
    }

    @Test func strikesThroughKeepingTheRegularFont() {
        let plain = runs("texto")
        let struck = runs("~~texto~~")
        #expect(struck.runs.contains { $0.strikethroughStyle != nil })
        #expect(struck.runs.first?.font == plain.runs.first?.font)
    }

    @Test func linksOnlyOpenableAddresses() {
        let safe = runs("[site](https://www.tabnews.com.br)")
        #expect(safe.runs.compactMap(\.link) == [URL(string: "https://www.tabnews.com.br")])
        let unsafe = runs("[clique](javascript:alert(1))")
        #expect(unsafe.runs.compactMap(\.link).isEmpty)
        #expect(String(unsafe.characters) == "clique")
    }

    @Test(arguments: ["https://a.com", "http://a.com", "mailto:a@b.com"])
    func opensWebAndMailAddresses(address: String) {
        #expect(MarkdownText.url(address) != nil)
    }

    @Test(arguments: ["javascript:alert(1)", "ftp://exemplo.com", "tably://home", "sem esquema"])
    func refusesEverythingElse(address: String) {
        #expect(MarkdownText.url(address) == nil)
    }

    @Test func numbersFootnoteReferences() {
        let text = MarkdownText.attributed(
            [.text("nota"), .footnoteReference("abc")], footnotes: ["abc": 2])
        #expect(String(text.characters) == "nota[2]")
    }

    @Test func knowsAParagraphOfImagesOnly() {
        #expect(
            MarkdownText.isImageOnly([
                .image(source: "https://a.com/a.png", title: nil, alt: "a"), .lineBreak,
            ]))
        #expect(
            !MarkdownText.isImageOnly([
                .text("logo: "), .image(source: "https://a.com/a.png", title: nil, alt: "a"),
            ]))
        #expect(!MarkdownText.isImageOnly([.text("só texto")]))
    }

    @Test func namesCodeBlocksAndDiagrams() {
        #expect(MarkdownText.codeTitle("swift") == .language("swift"))
        #expect(MarkdownText.codeTitle("Mermaid") == .diagram)
        #expect(MarkdownText.codeTitle("") == nil)
        #expect(MarkdownText.codeTitle(nil) == nil)
    }

    @Test(arguments: [
        ("https://a.com/a.png", true), ("http://a.com/a.png", true), ("mailto:a@b.com", false),
        ("javascript:x", false),
    ])
    func loadsImagesOnlyFromTheWeb(source: String, loads: Bool) {
        #expect((MarkdownText.imageURL(source) != nil) == loads)
    }

    @Test func readsTableRowsWithTheirHeaders() {
        let header: [[MarkdownInline]] = [[.text("Linguagem")], [.strong([.text("Ano")])], []]
        let row: [[MarkdownInline]] = [[.text("Swift")], [.text("2014")], [.code("x")]]
        #expect(MarkdownText.headerLabel(header) == "Linguagem, Ano, ")
        #expect(MarkdownText.rowLabel(header: header, row: row) == "Linguagem: Swift, Ano: 2014, x")
    }

    @Test func alignsTableColumns() {
        let table = MarkdownTable(alignments: [.none, .center, .trailing], header: [], rows: [])
        #expect(table.horizontalAlignment(ofColumn: 0) == .leading)
        #expect(table.horizontalAlignment(ofColumn: 1) == .center)
        #expect(table.horizontalAlignment(ofColumn: 2) == .trailing)
        #expect(table.horizontalAlignment(ofColumn: 9) == .leading)
    }

    @Test func numbersFootnotesAndListItems() {
        let document = MarkdownParser.parse("a[^x] b[^y]\n\n[^y]: Y\n\n[^x]: X")
        #expect(document.footnoteNumbers == ["y": 1, "x": 2])
        #expect(MarkdownList(ordered: true, start: 3, items: []).number(at: 2) == 5)
    }

    @Test func colorsCodeFromTheDesignSystem() {
        let text = MarkdownText.highlighted("let nome = \"Tably\"", language: "swift")
        #expect(String(text.characters) == "let nome = \"Tably\"")
        #expect(text.runs.compactMap(\.foregroundColor) == [Color.retroDenim, Color.retroTeal])
        #expect(CodeToken.Kind.comment.color == .secondary)
        #expect(CodeToken.Kind.plain.color == nil)
        #expect(MarkdownBlock.details(summary: [], blocks: []).receivesFocus == false)
        #expect(MarkdownBlock.rule.receivesFocus)
    }
}
