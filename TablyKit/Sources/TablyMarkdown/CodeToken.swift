import Foundation

public struct CodeToken: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case plain, keyword, type, string, number, comment
    }

    public var kind: Kind
    public var text: String

    public init(_ kind: Kind, _ text: String) {
        self.kind = kind
        self.text = text
    }
}
