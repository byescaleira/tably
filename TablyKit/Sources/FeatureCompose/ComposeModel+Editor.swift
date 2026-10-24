import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown

extension ComposeModel {
    public var shortcuts: [MarkdownShortcut] { MarkdownShortcut.allCases }

    public func editBody(_ text: AttributedString) {
        editor.edit(text)
        let plain = editor.plain
        if plain != body { body = plain }
    }

    public func insert(_ shortcut: MarkdownShortcut) {
        editor.insert(shortcut)
        body = editor.plain
        requestedFocus = .body
    }

    public var shortcutsTitle: String { String(appLocalized: "Markdown Shortcuts") }

    public var shortcutsFooter: String {
        String(
            appLocalized:
                "Tap a shortcut to add it where the cursor is. A blank line starts a new paragraph, and TabNews keeps every line break."
        )
    }

    public var shortcutHint: String {
        String(appLocalized: "Adds the Markdown where the cursor is.")
    }

    public func title(of shortcut: MarkdownShortcut) -> String {
        switch shortcut {
        case .heading: String(appLocalized: "Heading")
        case .bold: String(appLocalized: "Bold")
        case .italic: String(appLocalized: "Italic")
        case .link: String(appLocalized: "Link")
        case .list: String(appLocalized: "List")
        case .quote: String(appLocalized: "Quote")
        case .code: String(appLocalized: "Code Block")
        }
    }

    public static func symbol(of shortcut: MarkdownShortcut) -> String {
        switch shortcut {
        case .heading: "textformat.size"
        case .bold: "bold"
        case .italic: "italic"
        case .link: "link"
        case .list: "list.bullet"
        case .quote: "text.quote"
        case .code: "chevron.left.forwardslash.chevron.right"
        }
    }
}
