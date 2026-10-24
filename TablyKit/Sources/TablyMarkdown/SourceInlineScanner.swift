import Foundation

struct SourceInlineScanner {
    private static let backtick = UInt8(ascii: "`")
    private static let space = UInt8(ascii: " ")
    private static let tab = UInt8(ascii: "\t")
    private static let open = UInt8(ascii: "[")
    private static let close = UInt8(ascii: "]")
    private static let openParen = UInt8(ascii: "(")
    private static let closeParen = UInt8(ascii: ")")
    private static let bang = UInt8(ascii: "!")
    private static let underscore = UInt8(ascii: "_")
    private static let less = UInt8(ascii: "<")

    let bytes: [UInt8]
    let base: Int
    private(set) var spans: [MarkdownSpan] = []
    private var taken: [Bool]

    init(bytes: [UInt8], base: Int) {
        self.bytes = bytes
        self.base = base
        taken = Array(repeating: false, count: bytes.count)
    }

    mutating func scan() {
        scanCode()
        scanLinks()
        scanAddresses()
        scanPairs(Array("**".utf8), kind: .strong)
        scanPairs(Array("__".utf8), kind: .strong)
        scanPairs(Array("~~".utf8), kind: .strikethrough)
        scanPairs(Array("*".utf8), kind: .emphasis)
        scanPairs(Array("_".utf8), kind: .emphasis)
    }

    private mutating func scanCode() {
        var unmatched: Set<Int> = []
        var index = 0
        while index < bytes.count {
            guard bytes[index] == Self.backtick else {
                index += 1
                continue
            }
            let length = run(of: Self.backtick, at: index)
            guard !unmatched.contains(length),
                let closing = closingRun(length, after: index + length)
            else {
                unmatched.insert(length)
                index += length
                continue
            }
            mark(.marker, index, length)
            mark(.code, index + length, closing - index - length)
            mark(.marker, closing, length)
            take(index, closing + length - index)
            index = closing + length
        }
    }

    private mutating func scanLinks() {
        let closes = nextFree(Self.close)
        let parens = nextFree(Self.closeParen)
        var index = 0
        while index < bytes.count {
            guard bytes[index] == Self.open, !taken[index], index + 1 < bytes.count,
                let middle = closes[index + 1],
                middle + 2 < bytes.count, bytes[middle + 1] == Self.openParen,
                let end = parens[middle + 2]
            else {
                index += 1
                continue
            }
            let start =
                index > 0 && bytes[index - 1] == Self.bang && !taken[index - 1] ? index - 1 : index
            mark(.marker, start, index + 1 - start)
            mark(.link, index + 1, middle - index - 1)
            mark(.marker, middle, 2)
            mark(.address, middle + 2, end - middle - 2)
            mark(.marker, end, 1)
            take(start, index + 1 - start)
            take(middle, end + 1 - middle)
            index = end + 1
        }
    }

    private mutating func scanAddresses() {
        let prefixes = [Array("https://".utf8), Array("http://".utf8)]
        var index = 0
        while index < bytes.count {
            guard !taken[index], let prefix = prefixes.first(where: { starts(with: $0, at: index) })
            else {
                index += 1
                continue
            }
            var end = index + prefix.count
            while end < bytes.count, !isSpace(bytes[end]), bytes[end] != Self.less, !taken[end] {
                end += 1
            }
            mark(.address, index, end - index)
            take(index, end - index)
            index = end
        }
    }

    private mutating func scanPairs(_ token: [UInt8], kind: MarkdownSpan.Kind) {
        var index = 0
        while index < bytes.count {
            guard opens(token, at: index) else {
                index += 1
                continue
            }
            guard let closing = closer(token, after: index + token.count) else { return }
            mark(.marker, index, token.count)
            mark(kind, index + token.count, closing - index - token.count)
            mark(.marker, closing, token.count)
            take(index, token.count)
            take(closing, token.count)
            index = closing + token.count
        }
    }

    private func opens(_ token: [UInt8], at index: Int) -> Bool {
        guard free(token, at: index) else { return false }
        let after = index + token.count
        guard after < bytes.count, !isSpace(bytes[after]) else { return false }
        if token.first == Self.underscore, index > 0, isWordByte(bytes[index - 1]) { return false }
        return true
    }

    private func closer(_ token: [UInt8], after start: Int) -> Int? {
        var index = start + 1
        while index + token.count <= bytes.count {
            if free(token, at: index), !isSpace(bytes[index - 1]) {
                let after = index + token.count
                let isIntraword =
                    token.first == Self.underscore && after < bytes.count
                    && isWordByte(bytes[after])
                if !isIntraword { return index }
            }
            index += 1
        }
        return nil
    }

    private func free(_ token: [UInt8], at index: Int) -> Bool {
        guard starts(with: token, at: index) else { return false }
        return !taken[index..<index + token.count].contains(true)
    }

    private func starts(with token: [UInt8], at index: Int) -> Bool {
        guard index + token.count <= bytes.count else { return false }
        return bytes[index..<index + token.count].elementsEqual(token)
    }

    private func run(of byte: UInt8, at index: Int) -> Int {
        var end = index
        while end < bytes.count, bytes[end] == byte { end += 1 }
        return end - index
    }

    private func closingRun(_ length: Int, after start: Int) -> Int? {
        var index = start
        while index < bytes.count {
            guard bytes[index] == Self.backtick else {
                index += 1
                continue
            }
            let found = run(of: Self.backtick, at: index)
            if found == length { return index }
            index += found
        }
        return nil
    }

    private func nextFree(_ byte: UInt8) -> [Int?] {
        var next = [Int?](repeating: nil, count: bytes.count)
        var found: Int?
        for index in bytes.indices.reversed() {
            if !taken[index], bytes[index] == byte { found = index }
            next[index] = found
        }
        return next
    }

    private func isSpace(_ byte: UInt8) -> Bool {
        byte == Self.space || byte == Self.tab
    }

    private func isWordByte(_ byte: UInt8) -> Bool {
        byte >= 0x80 || (byte >= 0x30 && byte <= 0x39)
            || (byte | 0x20 >= 0x61 && byte | 0x20 <= 0x7A)
    }

    private mutating func mark(_ kind: MarkdownSpan.Kind, _ start: Int, _ length: Int) {
        guard length > 0 else { return }
        spans.append(MarkdownSpan(kind, base + start..<base + start + length))
    }

    private mutating func take(_ start: Int, _ length: Int) {
        for index in start..<start + length { taken[index] = true }
    }
}
