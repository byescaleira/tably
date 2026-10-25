import Foundation

final class ParseContext {
    static let maximumDepth = 32
    let patterns = Patterns()
    private(set) var depth = 0
    private(set) var references: [String: MarkdownReference] = [:]
    private(set) var footnotes: [MarkdownFootnote] = []

    func define(_ label: String, _ reference: MarkdownReference) {
        if references[label] == nil { references[label] = reference }
    }

    func addFootnote(_ label: String, blocks: [MarkdownBlock]) {
        guard !footnotes.contains(where: { $0.label == label }) else { return }
        footnotes.append(MarkdownFootnote(label: label, blocks: blocks))
    }

    func descend() -> Bool {
        guard depth < Self.maximumDepth else { return false }
        depth += 1
        return true
    }

    func ascend() {
        depth -= 1
    }

    func raw(_ text: String) -> [MarkdownInline] {
        text.isEmpty ? [] : [.text(text)]
    }
}
