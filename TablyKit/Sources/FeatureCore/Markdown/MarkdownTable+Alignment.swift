import SwiftUI
import TablyMarkdown

extension MarkdownTable {
    public func horizontalAlignment(ofColumn column: Int) -> HorizontalAlignment {
        guard alignments.indices.contains(column) else { return .leading }
        switch alignments[column] {
        case .none, .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }
}
