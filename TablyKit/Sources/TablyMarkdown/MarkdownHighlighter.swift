import Foundation

public enum MarkdownHighlighter {
    public static func spans(in text: String) -> [MarkdownSpan] {
        var scanner = SourceBlockScanner()
        for line in SourceLine.lines(of: text) {
            scanner.scan(line)
        }
        scanner.finish()
        return scanner.spans
    }
}

struct SourceLine {
    let text: String
    let offset: Int

    static func lines(of text: String) -> [SourceLine] {
        var lines: [SourceLine] = []
        var offset = 0
        for piece in text.utf8.split(
            separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false)
        {
            var bytes = Array(piece)
            if bytes.last == UInt8(ascii: "\r") { bytes.removeLast() }
            lines.append(SourceLine(text: String(decoding: bytes, as: UTF8.self), offset: offset))
            offset += piece.count + 1
        }
        return lines
    }
}

struct SourceBlockScanner {
    private struct OpenFence {
        let fence: BlockSyntax.Fence
        var body: [SourceLine] = []
    }

    private(set) var spans: [MarkdownSpan] = []
    private var openFence: OpenFence?

    mutating func scan(_ line: SourceLine) {
        if var open = openFence {
            if BlockSyntax.closes(open.fence, line.text) {
                closeFence(open)
                openFence = nil
                mark(.marker, line.offset, line.text.utf8.count)
            } else {
                open.body.append(line)
                openFence = open
            }
            return
        }
        if let fence = BlockSyntax.fence(line.text) {
            openFence = OpenFence(fence: fence)
            mark(.marker, line.offset, line.text.utf8.count)
            return
        }
        scanContainer(line.text, offset: line.offset, depth: 0)
    }

    mutating func finish() {
        if let open = openFence { closeFence(open) }
        openFence = nil
    }

    private mutating func scanContainer(_ text: String, offset: Int, depth: Int) {
        guard depth < 32 else { return inline(text, offset: offset) }
        if BlockSyntax.isQuote(text) {
            let indent = text.indentation
            var width = 1
            if text.dropFirst(indent + 1).first == " " { width += 1 }
            mark(.quote, offset, text.utf8.count)
            mark(.marker, offset + indent, width)
            let rest = String(text.dropFirst(indent + width))
            scanContainer(rest, offset: offset + indent + width, depth: depth + 1)
        } else if let heading = BlockSyntax.heading(text) {
            let indent = text.indentation
            var width = heading.level
            if text.dropFirst(indent + width).first == " " { width += 1 }
            mark(.heading(heading.level), offset, text.utf8.count)
            mark(.marker, offset + indent, width)
            inline(String(text.dropFirst(indent + width)), offset: offset + indent + width)
        } else if BlockSyntax.isThematicBreak(text) || Self.isSetextUnderline(text) {
            mark(.marker, offset, text.utf8.count)
        } else if let marker = BlockSyntax.listMarker(text), !marker.content.isEmpty {
            listItem(text, marker: marker, offset: offset)
        } else {
            inline(text, offset: offset)
        }
    }

    private mutating func listItem(_ text: String, marker: BlockSyntax.ListMarker, offset: Int) {
        let indent = text.indentation
        let width = marker.offset - indent
        mark(.marker, offset + indent, width)
        var content = marker.content
        var contentOffset = offset + marker.offset
        if content.hasPrefix("[ ] ") || content.lowercased().hasPrefix("[x] ") {
            mark(.marker, contentOffset, 3)
            content = String(content.dropFirst(3))
            contentOffset += 3
        }
        inline(content, offset: contentOffset)
    }

    private mutating func inline(_ text: String, offset: Int) {
        var scanner = SourceInlineScanner(bytes: Array(text.utf8), base: offset)
        scanner.scan()
        spans += scanner.spans
    }

    private mutating func closeFence(_ open: OpenFence) {
        guard let first = open.body.first, let last = open.body.last else { return }
        let end = last.offset + last.text.utf8.count
        mark(.codeBlock, first.offset, end - first.offset)
        let code = open.body.map(\.text).joined(separator: "\n")
        var cursor = first.offset
        var lineIndex = 0
        for token in CodeHighlighter.tokens(code, language: open.fence.language) {
            let length = token.text.utf8.count
            if token.kind != .plain {
                mark(.codeToken(token.kind), cursor, length)
            }
            cursor += length
            let breaks = token.text.utf8.count { $0 == UInt8(ascii: "\n") }
            guard breaks > 0 else { continue }
            for _ in 0..<breaks {
                let previous = open.body[lineIndex]
                lineIndex += 1
                guard lineIndex < open.body.count else { break }
                cursor +=
                    open.body[lineIndex].offset - (previous.offset + previous.text.utf8.count + 1)
            }
        }
    }

    private mutating func mark(_ kind: MarkdownSpan.Kind, _ start: Int, _ length: Int) {
        guard length > 0 else { return }
        spans.append(MarkdownSpan(kind, start..<start + length))
    }

    private static func isSetextUnderline(_ text: String) -> Bool {
        guard text.indentation <= 3 else { return false }
        let marks = text.trimmedSpaces
        return marks.count >= 3 && marks.allSatisfy { $0 == "=" }
    }
}
