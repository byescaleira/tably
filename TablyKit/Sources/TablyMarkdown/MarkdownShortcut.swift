import Foundation

public enum MarkdownShortcut: String, CaseIterable, Identifiable, Sendable {
    case heading, bold, italic, link, list, quote, code

    public struct Edit: Equatable, Sendable {
        public var text: String
        public var selection: Range<Int>

        public init(text: String, selection: Range<Int>) {
            self.text = text
            self.selection = selection
        }
    }

    public var id: String { rawValue }

    public var syntax: String {
        switch self {
        case .heading: "##"
        case .bold: "**"
        case .italic: "*"
        case .link: "[ ]( )"
        case .list: "-"
        case .quote: ">"
        case .code: "```"
        }
    }

    public func applied(to text: String, selection: Range<Int>) -> Edit {
        let bytes = Array(text.utf8)
        let lower = min(max(selection.lowerBound, 0), bytes.count)
        let upper = min(max(selection.upperBound, lower), bytes.count)
        let edit = Splice(bytes: bytes, lower: lower, upper: upper)
        switch self {
        case .heading: return edit.prefixingLines(with: "## ")
        case .list: return edit.prefixingLines(with: "- ")
        case .quote: return edit.prefixingLines(with: "> ")
        case .bold: return edit.wrapping("**", "**")
        case .italic: return edit.wrapping("*", "*")
        case .link: return edit.link()
        case .code: return edit.codeBlock()
        }
    }
}

private struct Splice {
    let bytes: [UInt8]
    let lower: Int
    let upper: Int

    private static let newline = UInt8(ascii: "\n")

    private var before: [UInt8] { Array(bytes[..<lower]) }
    private var selected: [UInt8] { Array(bytes[lower..<upper]) }
    private var after: [UInt8] { Array(bytes[upper...]) }

    func wrapping(_ opening: String, _ closing: String) -> MarkdownShortcut.Edit {
        let open = Array(opening.utf8)
        let start = lower + open.count
        return edit(
            before + open + selected + Array(closing.utf8) + after,
            start..<start + selected.count)
    }

    func link() -> MarkdownShortcut.Edit {
        let address = Array("https://".utf8)
        if selected.isEmpty {
            return edit(
                before + Array("[](".utf8) + address + Array(")".utf8) + after,
                lower + 1..<lower + 1)
        }
        let start = lower + 1 + selected.count + 2
        return edit(
            before + Array("[".utf8) + selected + Array("](".utf8) + address + Array(")".utf8)
                + after,
            start..<start + address.count)
    }

    func codeBlock() -> MarkdownShortcut.Edit {
        let leading = lower == 0 || bytes[lower - 1] == Self.newline ? [] : [Self.newline]
        let trailing = upper == bytes.count || bytes[upper] == Self.newline ? [] : [Self.newline]
        let fence = Array("```".utf8)
        let start = lower + leading.count + fence.count + 1
        return edit(
            before + leading + fence + [Self.newline] + selected + [Self.newline] + fence
                + trailing + after,
            start..<start + selected.count)
    }

    func prefixingLines(with prefix: String) -> MarkdownShortcut.Edit {
        let marker = Array(prefix.utf8)
        var starts = [lineStart(of: lower)]
        var index = starts[0]
        while index < upper {
            if bytes[index] == Self.newline, index + 1 <= upper { starts.append(index + 1) }
            index += 1
        }
        if upper > lower, let last = starts.last, last == upper { starts.removeLast() }
        var result: [UInt8] = []
        var cursor = 0
        for start in starts {
            result += bytes[cursor..<start] + marker
            cursor = start
        }
        result += bytes[cursor...]
        let shift = marker.count
        return edit(result, lower + shift..<upper + shift * starts.count)
    }

    private func lineStart(of offset: Int) -> Int {
        var index = offset
        while index > 0, bytes[index - 1] != Self.newline { index -= 1 }
        return index
    }

    private func edit(_ bytes: [UInt8], _ selection: Range<Int>) -> MarkdownShortcut.Edit {
        MarkdownShortcut.Edit(text: String(decoding: bytes, as: UTF8.self), selection: selection)
    }
}
