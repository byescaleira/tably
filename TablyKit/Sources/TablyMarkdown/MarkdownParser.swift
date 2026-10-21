import Foundation

public enum MarkdownParser {
    public static func parse(_ text: String) -> MarkdownDocument {
        let context = ParseContext()
        let blocks = BlockParser.parse(SourceLines.split(text), context: context)
        let footnotes = context.footnotes.map {
            MarkdownFootnote(
                label: $0.label, blocks: InlineResolver.resolve($0.blocks, context: context))
        }
        return MarkdownDocument(
            blocks: InlineResolver.resolve(blocks, context: context), footnotes: footnotes)
    }
}
