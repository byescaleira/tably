import Foundation

enum HTMLEntities {
    static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{00A0}",
        "copy": "©", "reg": "®", "trade": "™", "hellip": "…", "mdash": "—", "ndash": "–",
        "laquo": "«", "raquo": "»", "euro": "€", "middot": "·", "times": "×", "divide": "÷",
        "deg": "°", "plusmn": "±", "larr": "←", "rarr": "→", "uarr": "↑", "darr": "↓",
    ]

    static func decode(_ characters: [Character], at start: Int, patterns: Patterns) -> (
        String, Int
    )? {
        let window = String(characters[start..<min(characters.count, start + 40)])
        if let match = window.prefixMatch(of: patterns.decimalEntity),
            let value = UInt32(match.output.1), let scalar = Unicode.Scalar(value), value != 0
        {
            return (String(Character(scalar)), match.output.0.count)
        }
        if let match = window.prefixMatch(of: patterns.hexEntity),
            let value = UInt32(match.output.1, radix: 16), let scalar = Unicode.Scalar(value),
            value != 0
        {
            return (String(Character(scalar)), match.output.0.count)
        }
        if let match = window.prefixMatch(of: patterns.namedEntity),
            let text = named[String(match.output.1)]
        {
            return (text, match.output.0.count)
        }
        return nil
    }

    static func unescape(_ text: String, patterns: Patterns) -> String {
        let characters = Array(text)
        var result = ""
        var index = 0
        while index < characters.count {
            let character = characters[index]
            if character == "\\", index + 1 < characters.count,
                characters[index + 1].isASCIIPunctuation
            {
                result.append(characters[index + 1])
                index += 2
            } else if character == "&",
                let (decoded, length) = decode(characters, at: index, patterns: patterns)
            {
                result += decoded
                index += length
            } else {
                result.append(character)
                index += 1
            }
        }
        return result
    }
}

extension Character {
    var isASCIIPunctuation: Bool {
        isASCII && (isPunctuation || isSymbol)
    }

    var isMarkdownPunctuation: Bool {
        isPunctuation || isSymbol
    }
}
