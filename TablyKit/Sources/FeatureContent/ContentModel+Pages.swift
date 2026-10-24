import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

public enum ReaderItem: Hashable, Sendable {
    case header
    case block(Int)
    case footnotes
}

extension ContentModel {
    public var readerItems: [ReaderItem] {
        guard let document = displayedDocument, hasBody else { return [.header] }
        var items: [ReaderItem] = [.header] + document.blocks.indices.map(ReaderItem.block)
        if !document.footnotes.isEmpty { items.append(.footnotes) }
        return items
    }

    public var readerHeadings: Set<Int> {
        readerPositions { block in
            if case .heading = block { true } else { false }
        }
    }

    public var readerCode: Set<Int> {
        readerPositions { block in
            if case .code = block { true } else { false }
        }
    }

    private func readerPositions(where matches: (MarkdownBlock) -> Bool) -> Set<Int> {
        guard let blocks = displayedDocument?.blocks else { return [] }
        return Set(
            readerItems.indices.filter { position in
                guard case .block(let index) = readerItems[position], blocks.indices.contains(index)
                else { return false }
                return matches(blocks[index])
            })
    }

    public func pageIndicator(spread: Int, pageCount: Int) -> String {
        let first = spread * 2 + 1
        let last = min(first + 1, pageCount)
        return first >= last
            ? String(appLocalized: "Page \(first) of \(pageCount)")
            : String(appLocalized: "Pages \(first)–\(last) of \(pageCount)")
    }

    public var hasCommentsToRead: Bool { (publication?.commentCount ?? 0) > 0 }

    public func pageHint(isLastSpread: Bool) -> String {
        guard isLastSpread else {
            return String(appLocalized: "Press right or select for the next page.")
        }
        return hasCommentsToRead
            ? String(appLocalized: "Select to read the comments.")
            : String(appLocalized: "End of the post.")
    }
}
