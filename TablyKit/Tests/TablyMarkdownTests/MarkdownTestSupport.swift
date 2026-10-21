import TablyMarkdown

func blocks(_ text: String) -> [MarkdownBlock] {
    MarkdownParser.parse(text).blocks
}

func paragraph(_ text: String) -> MarkdownBlock {
    .paragraph(lines(text))
}

func paragraph(_ inlines: MarkdownInline...) -> MarkdownBlock {
    .paragraph(inlines)
}

func lines(_ text: String) -> [MarkdownInline] {
    var inlines: [MarkdownInline] = []
    for (index, line) in text.components(separatedBy: "\n").enumerated() {
        if index > 0 { inlines.append(.lineBreak) }
        if !line.isEmpty { inlines.append(.text(line)) }
    }
    return inlines
}

func inlines(_ text: String) -> [MarkdownInline] {
    guard case .paragraph(let content) = MarkdownParser.parse(text).blocks.first else { return [] }
    return content
}

func heading(_ level: Int, _ text: String) -> MarkdownBlock {
    .heading(level: level, content: text.isEmpty ? [] : [.text(text)])
}

func item(_ blocks: MarkdownBlock..., task: MarkdownListItem.Task? = nil) -> MarkdownListItem {
    MarkdownListItem(task: task, blocks: blocks)
}
