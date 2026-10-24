import Foundation
import SwiftUI
import TablyMarkdown
import Testing

@testable import FeatureCore

@MainActor
struct MarkdownEditorStateTests {
    private func font(of text: AttributedString, at offset: Int) -> Font? {
        let index = text.utf8.index(text.startIndex, offsetBy: offset)
        return text[index..<text.utf8.index(after: index)].runs.first?.font
    }

    @Test func loadingStylesTheMarkdownWithoutChangingIt() {
        let editor = MarkdownEditorState()
        editor.load("# Título\nTexto **forte**")
        #expect(editor.plain == "# Título\nTexto **forte**")
        #expect(font(of: editor.text, at: 2) == .system(.title, design: .rounded, weight: .bold))
        let strong = editor.plain.utf8.count - 3
        #expect(
            font(of: editor.text, at: strong) == .system(.body, design: .rounded, weight: .bold))
        #expect(!editor.hasCursor)
    }

    @Test func editingRestylesTheSameCharacters() {
        let editor = MarkdownEditorState()
        editor.load("Olá")
        var typed = editor.text
        typed.append(AttributedString(" `código`"))
        typed.font = .largeTitle
        editor.edit(typed)
        #expect(editor.plain == "Olá `código`")
        let code = editor.plain.utf8.count - 3
        #expect(font(of: editor.text, at: code) == .system(.body, design: .monospaced))
        #expect(font(of: editor.text, at: 0) == .system(.body, design: .rounded, weight: .regular))
    }

    @Test func aShortcutGoesToTheEndUntilThereIsACursor() {
        let editor = MarkdownEditorState()
        editor.load("Texto")
        editor.insert(.bold)
        #expect(editor.plain == "Texto****")
        #expect(editor.selectedRange == 7..<7)
        editor.selection = AttributedTextSelection(insertionPoint: editor.text.startIndex)
        editor.insert(.heading)
        #expect(editor.plain == "## Texto****")
        #expect(editor.selectedRange == 3..<3)
    }

    @Test func aSelectedWordIsWrapped() {
        let editor = MarkdownEditorState()
        editor.load("um dois")
        let start = editor.text.utf8.index(editor.text.startIndex, offsetBy: 3)
        editor.selection = AttributedTextSelection(range: start..<editor.text.endIndex)
        editor.insert(.italic)
        #expect(editor.plain == "um *dois*")
        #expect(editor.selectedRange == 4..<8)
    }

    @Test func aLongPostRestylesQuickly() {
        let paragraph = "## Título\nTexto com **negrito**, `código` e [link](https://a.b).\n\n"
        let editor = MarkdownEditorState()
        editor.load(String(repeating: paragraph, count: 20_000 / paragraph.count))
        var typed = editor.text
        typed.append(AttributedString("x"))
        let elapsed = ContinuousClock().measure { editor.edit(typed) }
        #expect(elapsed < .milliseconds(250))
    }

    @Test func typingInTheMiddleKeepsTheCursorThere() {
        let editor = MarkdownEditorState()
        editor.load("abcdef")
        var typed = editor.text
        let middle = typed.utf8.index(typed.startIndex, offsetBy: 3)
        typed.insert(AttributedString("**X**"), at: middle)
        editor.edit(typed)
        let after = editor.text.utf8.index(editor.text.startIndex, offsetBy: 8)
        editor.selection = AttributedTextSelection(insertionPoint: after)
        #expect(editor.plain == "abc**X**def")
        #expect(editor.selectedRange == 8..<8)
        editor.insert(.italic)
        #expect(editor.plain == "abc**X****def")
    }

    @Test func aSelectionFromAnotherTextFallsBackToTheEnd() {
        let editor = MarkdownEditorState()
        editor.load("um texto bem mais longo")
        let stale = editor.text
        editor.selection = AttributedTextSelection(insertionPoint: stale.endIndex)
        editor.load("curto")
        editor.selection = AttributedTextSelection(insertionPoint: stale.endIndex)
        #expect(editor.selectedRange == 5..<5)
    }
}
