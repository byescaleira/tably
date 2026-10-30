import SwiftUI
import TablyDesignSystem
import TablyMarkdown

public enum MarkdownSource {
    public static func styled(_ text: String, tint: Color) -> AttributedString {
        var result = AttributedString(text)
        restyle(&result, tint: tint)
        return result
    }

    public static func restyle(_ text: inout AttributedString, tint: Color) {
        var offset = 0
        for run in runs(String(text.characters)) {
            let lower = text.utf8.index(text.startIndex, offsetBy: offset)
            let upper = text.utf8.index(lower, offsetBy: run.length)
            let attributes = run.style.attributes(tint: tint)
            offset += run.length
            let current = text[lower..<upper].runs
            if current.count == 1, current.first?.attributes == attributes { continue }
            text[lower..<upper].setAttributes(attributes)
        }
    }

    static func runs(_ text: String) -> [Run] {
        let count = text.utf8.count
        guard count > 0 else { return [] }
        var styles = Array(repeating: Style(), count: count)
        for span in MarkdownHighlighter.spans(in: text) {
            let range = span.range.clamped(to: 0..<count)
            for index in range { styles[index].apply(span.kind) }
        }
        var runs: [Run] = []
        for style in styles {
            if let last = runs.last, last.style == style {
                runs[runs.count - 1].length += 1
            } else {
                runs.append(Run(style: style, length: 1))
            }
        }
        return runs
    }

    struct Run: Equatable {
        var style: Style
        var length: Int
    }

    struct Style: Equatable {
        var heading: Int?
        var isBold = false
        var isItalic = false
        var isCode = false
        var isBlock = false
        var isStruck = false
        var isMarker = false
        var isQuote = false
        var isLink = false
        var isAddress = false
        var token: CodeToken.Kind?

        mutating func apply(_ kind: MarkdownSpan.Kind) {
            switch kind {
            case .marker: isMarker = true
            case .heading(let level): heading = level
            case .strong: isBold = true
            case .emphasis: isItalic = true
            case .strikethrough: isStruck = true
            case .code: isCode = true
            case .codeBlock: isBlock = true
            case .codeToken(let kind): token = kind
            case .quote: isQuote = true
            case .link: isLink = true
            case .address: isAddress = true
            }
        }

        func attributes(tint: Color) -> AttributeContainer {
            var container = AttributeContainer()
            container.font = font
            container.foregroundColor = color(tint: tint)
            if isCode || isBlock { container.backgroundColor = .subtleFill }
            if isStruck { container.strikethroughStyle = .single }
            return container
        }

        private var font: Font {
            let style = textStyle
            if isCode || isBlock { return .system(style, design: .monospaced) }
            let weight: Font.Weight = isBold || heading != nil ? headingWeight : .regular
            if isItalic { return .system(style, design: .default, weight: weight).italic() }
            if style.isTitle { return .emphasis(style, weight: weight) }
            return .system(style, weight: weight)
        }

        private var textStyle: Font.TextStyle {
            switch heading {
            case 1: .title
            case 2: .title2
            case 3: .title3
            case 4: .headline
            case .some: .subheadline
            case nil: .body
            }
        }

        private var headingWeight: Font.Weight {
            switch heading {
            case 1, 2: .bold
            case .some: .semibold
            case nil: .bold
            }
        }

        private func color(tint: Color) -> Color {
            if let token, let color = token.color { return color }
            if isMarker || isAddress { return .secondary }
            if isLink { return tint }
            if isQuote || heading == 6 { return .secondary }
            return .primary
        }
    }
}
