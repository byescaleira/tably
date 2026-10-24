import Observation
import SwiftUI
import TablyMarkdown

@MainActor @Observable
public final class MarkdownEditorState {
    public private(set) var text = AttributedString()
    public var selection = AttributedTextSelection() {
        didSet { hasCursor = true }
    }
    public private(set) var hasCursor = false
    @ObservationIgnored public private(set) var tint: Color = .accentColor

    public init() {}

    public var plain: String { String(text.characters) }

    public func load(_ plain: String) {
        guard plain != self.plain else { return }
        text = MarkdownSource.styled(plain, tint: tint)
        selection = AttributedTextSelection(insertionPoint: text.endIndex)
        hasCursor = false
    }

    public func edit(_ edited: AttributedString) {
        var restyled = edited
        MarkdownSource.restyle(&restyled, tint: tint)
        if restyled != text { text = restyled }
    }

    public func use(tint: Color) {
        guard tint != self.tint else { return }
        self.tint = tint
        var restyled = text
        MarkdownSource.restyle(&restyled, tint: tint)
        text = restyled
    }

    public var selectedRange: Range<Int> {
        let end = text.utf8.count
        guard hasCursor, let range = Self.range(of: selection, in: text) else { return end..<end }
        return range
    }

    public func insert(_ shortcut: MarkdownShortcut) {
        let edit = shortcut.applied(to: plain, selection: selectedRange)
        text = MarkdownSource.styled(edit.text, tint: tint)
        selection = selection(at: edit.selection)
    }

    private func selection(at range: Range<Int>) -> AttributedTextSelection {
        let lower = index(at: range.lowerBound)
        let upper = index(at: range.upperBound)
        return lower == upper
            ? AttributedTextSelection(insertionPoint: lower)
            : AttributedTextSelection(range: lower..<upper)
    }

    private static func range(of selection: AttributedTextSelection, in text: AttributedString)
        -> Range<Int>?
    {
        let bounds = text.startIndex...text.endIndex
        let lower: AttributedString.Index
        let upper: AttributedString.Index
        switch selection.indices(in: text) {
        case .insertionPoint(let index):
            lower = index
            upper = index
        case .ranges(let ranges):
            guard let first = ranges.ranges.first, let last = ranges.ranges.last else { return nil }
            lower = first.lowerBound
            upper = last.upperBound
        }
        guard bounds.contains(lower), bounds.contains(upper) else { return nil }
        let start = text.utf8.distance(from: text.startIndex, to: lower)
        return start..<start + text.utf8.distance(from: lower, to: upper)
    }

    private func index(at offset: Int) -> AttributedString.Index {
        text.utf8.index(text.startIndex, offsetBy: min(max(offset, 0), text.utf8.count))
    }
}
