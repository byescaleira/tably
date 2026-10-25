import Foundation

public struct MarkdownList: Hashable, Sendable {
    public var ordered: Bool
    public var start: Int
    public var isTight: Bool
    public var items: [MarkdownListItem]

    public init(ordered: Bool, start: Int = 1, isTight: Bool = true, items: [MarkdownListItem]) {
        self.ordered = ordered
        self.start = start
        self.isTight = isTight
        self.items = items
    }

    public func number(at index: Int) -> Int {
        start + index
    }
}

public struct MarkdownListItem: Hashable, Sendable {
    public enum Task: Hashable, Sendable {
        case open, done
    }

    public var task: Task?
    public var blocks: [MarkdownBlock]

    public init(task: Task? = nil, blocks: [MarkdownBlock]) {
        self.task = task
        self.blocks = blocks
    }
}
