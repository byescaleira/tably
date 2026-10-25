import Foundation

public struct MarkdownTable: Hashable, Sendable {
    public enum Alignment: Hashable, Sendable {
        case none, leading, center, trailing
    }

    public var alignments: [Alignment]
    public var header: [[MarkdownInline]]
    public var rows: [[[MarkdownInline]]]

    public init(alignments: [Alignment], header: [[MarkdownInline]], rows: [[[MarkdownInline]]]) {
        self.alignments = alignments
        self.header = header
        self.rows = rows
    }
}
