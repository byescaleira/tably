import TablyMarkdown

func blocks(_ text: String) -> [MarkdownBlock] {
    MarkdownParser.parse(text).blocks
}

func paragraph(_ text: String) -> MarkdownBlock {
    .paragraph([.text(text)])
}

func heading(_ level: Int, _ text: String) -> MarkdownBlock {
    .heading(level: level, content: text.isEmpty ? [] : [.text(text)])
}

func item(_ blocks: MarkdownBlock..., task: MarkdownListItem.Task? = nil) -> MarkdownListItem {
    MarkdownListItem(task: task, blocks: blocks)
}
