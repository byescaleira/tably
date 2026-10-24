import Foundation
import TablyMarkdown
import Testing

struct ShortcutTests {
    private func apply(_ shortcut: MarkdownShortcut, _ text: String, _ selection: Range<Int>)
        -> (String, String)
    {
        let edit = shortcut.applied(to: text, selection: selection)
        let bytes = Array(edit.text.utf8)
        return (edit.text, String(decoding: bytes[edit.selection], as: UTF8.self))
    }

    @Test func boldWrapsTheSelectionAndKeepsItSelected() {
        let (text, selected) = apply(.bold, "Olá mundo", 5..<10)
        #expect(text == "Olá **mundo**")
        #expect(selected == "mundo")
    }

    @Test func anEmptySelectionPutsTheCursorBetweenTheMarks() {
        let edit = MarkdownShortcut.italic.applied(to: "Oi ", selection: 3..<3)
        #expect(edit.text == "Oi **")
        #expect(edit.selection == 4..<4)
    }

    @Test func linesGetTheirPrefixAtTheStart() {
        #expect(apply(.heading, "Um\nDois", 5..<5).0 == "Um\n## Dois")
        #expect(apply(.list, "Um\nDois", 0..<7).0 == "- Um\n- Dois")
        let edit = MarkdownShortcut.quote.applied(to: "Um\nDois", selection: 0..<7)
        #expect(edit.selection == 2..<11)
    }

    @Test func aLinkSelectsTheAddressToReplace() {
        let (text, selected) = apply(.link, "site", 0..<4)
        #expect(text == "[site](https://)")
        #expect(selected == "https://")
        let empty = MarkdownShortcut.link.applied(to: "", selection: 0..<0)
        #expect(empty.text == "[](https://)")
        #expect(empty.selection == 1..<1)
    }

    @Test func aCodeBlockStartsOnItsOwnLine() {
        let edit = MarkdownShortcut.code.applied(to: "Veja", selection: 4..<4)
        #expect(edit.text == "Veja\n```\n\n```")
        #expect(edit.selection == 9..<9)
    }

    @Test func aSelectionPastTheEndIsClamped() {
        #expect(MarkdownShortcut.bold.applied(to: "a", selection: 5..<9).text == "a****")
    }
}
