import Foundation

public struct MarkdownDocument: Hashable, Sendable {
    public var blocks: [MarkdownBlock]
    public var footnotes: [MarkdownFootnote]

    public init(blocks: [MarkdownBlock], footnotes: [MarkdownFootnote] = []) {
        self.blocks = blocks
        self.footnotes = footnotes
    }
}

public struct MarkdownFootnote: Hashable, Sendable {
    public var label: String
    public var blocks: [MarkdownBlock]

    public init(label: String, blocks: [MarkdownBlock]) {
        self.label = label
        self.blocks = blocks
    }
}
