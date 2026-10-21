import SwiftUI
import TablyDesignSystem
import TablyMarkdown

extension CodeToken.Kind {
    public var color: Color? {
        switch self {
        case .plain: nil
        case .keyword: .retroDenim
        case .type: .retroPlum
        case .string: .retroTeal
        case .number: .retroBrown
        case .comment: .secondary
        }
    }
}
