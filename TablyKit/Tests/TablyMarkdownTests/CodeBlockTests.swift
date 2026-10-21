import TablyMarkdown
import Testing

struct CodeBlockTests {
    @Test func readsFencedCodeWithItsLanguage() {
        let source = "```swift\nlet a = 1\n\nprint(a)\n```"
        #expect(blocks(source) == [.code(language: "swift", text: "let a = 1\n\nprint(a)")])
    }

    @Test func keepsMarkdownInsideCodeAsIs() {
        #expect(
            blocks("~~~\n# não é título\n- nem lista\n~~~") == [
                .code(language: nil, text: "# não é título\n- nem lista")
            ])
    }

    @Test func aLongerFenceClosesOnlyWithAsManyMarks() {
        #expect(
            blocks("````\n```\ndentro\n```\n````") == [
                .code(language: nil, text: "```\ndentro\n```")
            ])
    }

    @Test func anUnclosedFenceRunsToTheEnd() {
        #expect(blocks("```js\nconsole.log(1)") == [.code(language: "js", text: "console.log(1)")])
    }

    @Test func removesTheIndentationOfTheFence() {
        #expect(
            blocks("  ```\n  dois\n    quatro\n  ```") == [
                .code(language: nil, text: "dois\n  quatro")
            ])
    }

    @Test func readsIndentedCodeWithoutTrailingBlankLines() {
        #expect(
            blocks("    um\n\n    dois\n\n\nTexto") == [
                .code(language: nil, text: "um\n\ndois"), paragraph("Texto"),
            ])
    }

    @Test func anIndentedLineContinuesAParagraph() {
        #expect(blocks("Texto\n    continua") == [paragraph("Texto\ncontinua")])
    }

    @Test func readsMathBlocks() {
        #expect(blocks("$$\nE = mc^2\n$$") == [.math("E = mc^2")])
    }

    @Test func keepsMermaidAsCodeWithItsLanguage() {
        #expect(
            blocks("```mermaid\ngraph TD; A-->B\n```") == [
                .code(language: "mermaid", text: "graph TD; A-->B")
            ])
    }
}
