import Foundation

final class ParseContext {
    private(set) var references: [String: MarkdownReference] = [:]
    private(set) var footnotes: [MarkdownFootnote] = []

    func define(_ label: String, _ reference: MarkdownReference) {
        if references[label] == nil { references[label] = reference }
    }

    func addFootnote(_ label: String, blocks: [MarkdownBlock]) {
        guard !footnotes.contains(where: { $0.label == label }) else { return }
        footnotes.append(MarkdownFootnote(label: label, blocks: blocks))
    }

    func raw(_ text: String) -> [MarkdownInline] {
        text.isEmpty ? [] : [.text(text)]
    }
}
