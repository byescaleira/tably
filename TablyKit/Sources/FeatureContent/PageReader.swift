import CoreGraphics
import FeatureCore
import Foundation
import Observation
import TablyDesignSystem

@MainActor @Observable
public final class PageReader {
    public enum Step: Equatable, Sendable {
        case turned, comments, stay
    }

    public static let gap: CGFloat = .spaceXL * 2
    public static let spacing: CGFloat = .spaceL

    public var heights: [ReaderItem: CGFloat] = [:]
    public var size = CGSize.zero
    public var oneLine: CGFloat = 0
    public var twoLines: CGFloat = 0
    public var codeOneLine: CGFloat = 0
    public var codeTwoLines: CGFloat = 0
    public private(set) var spread = 0
    @ObservationIgnored private var hasRestored = false
    @ObservationIgnored private let content: ContentModel

    public init(content: ContentModel) {
        self.content = content
    }

    public var columnWidth: CGFloat { max((size.width - Self.gap) / 2, 1) }
    public var pageHeight: CGFloat { max(size.height, 1) }
    public var lineHeight: CGFloat { twoLines - oneLine }
    public var codeLineHeight: CGFloat { codeTwoLines - codeOneLine }

    public var pages: [ReaderPage] {
        let items = content.readerItems
        guard lineHeight > 0, codeLineHeight > 0,
            size.height > lineHeight * ReaderPagination.minimumSliceLines,
            items.allSatisfy({ heights[$0] != nil })
        else { return [] }
        let codeLines = Dictionary(
            uniqueKeysWithValues: content.readerCode.map { ($0, Double(codeLineHeight)) })
        return ReaderPagination.pages(
            heights: items.map { Double(heights[$0] ?? 0) }, pageHeight: Double(pageHeight),
            spacing: Double(Self.spacing), lineHeight: Double(lineHeight),
            lineHeights: codeLines, keepsWithNext: content.readerHeadings)
    }

    public var spreads: Int { ReaderPagination.spreadCount(pages: pages.count) }
    public var isLastSpread: Bool { spread >= spreads - 1 }
    public var progress: Double { ReaderPagination.progress(spread: spread, spreads: spreads) }
    public var visiblePages: [Int] { [spread * 2, spread * 2 + 1] }

    public var indicator: String {
        content.pageIndicator(spread: spread, pageCount: pages.count)
    }

    public var hint: String { content.pageHint(isLastSpread: isLastSpread) }

    public func advance() -> Step {
        guard !isLastSpread else { return content.hasCommentsToRead ? .comments : .stay }
        spread += 1
        return .turned
    }

    public func goBack() -> Step {
        guard spread > 0 else { return .stay }
        spread -= 1
        return .turned
    }

    public func pagesChanged() {
        spread = min(spread, max(spreads - 1, 0))
        guard !hasRestored, spreads > 0 else { return }
        hasRestored = true
        if let progress = content.takeRestoredProgress() {
            spread = ReaderPagination.spread(for: progress, spreads: spreads)
        }
    }
}
