import Foundation

enum InlinePiece {
    struct Delimiter {
        let character: Character
        var count: Int
        let length: Int
        let canOpen: Bool
        let canClose: Bool
    }

    struct Opener {
        let isImage: Bool
        let start: Int
        var isActive: Bool
    }

    case node(MarkdownInline)
    case delimiter(Delimiter)
    case opener(Opener)
    case html(String)
}
