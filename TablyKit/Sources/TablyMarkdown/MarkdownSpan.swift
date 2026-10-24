import Foundation

public struct MarkdownSpan: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case marker
        case heading(Int)
        case strong
        case emphasis
        case strikethrough
        case code
        case codeBlock
        case codeToken(CodeToken.Kind)
        case quote
        case link
        case address
    }

    public var kind: Kind
    public var range: Range<Int>

    public init(_ kind: Kind, _ range: Range<Int>) {
        self.kind = kind
        self.range = range
    }
}
