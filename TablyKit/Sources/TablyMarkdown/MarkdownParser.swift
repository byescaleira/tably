import Foundation

public enum MarkdownParser {
    public static func parse(_ text: String) -> MarkdownDocument {
        let context = ParseContext()
        let blocks = BlockParser.parse(SourceLines.split(text), context: context)
        return MarkdownDocument(blocks: blocks, footnotes: context.footnotes)
    }
}
