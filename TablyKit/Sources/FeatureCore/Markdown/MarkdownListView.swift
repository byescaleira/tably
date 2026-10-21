import SwiftUI
import TablyDesignSystem
import TablyMarkdown

struct MarkdownListView: View {
    let list: MarkdownList

    var body: some View {
        VStack(alignment: .leading, spacing: list.isTight ? .spaceXS : .spaceM) {
            ForEach(Array(list.items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: .spaceS) {
                    MarkdownListMarker(list: list, index: index, task: item.task)
                    VStack(alignment: .leading, spacing: .spaceS) {
                        MarkdownBlocks(blocks: item.blocks)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue(taskValue(item.task))
            }
        }
    }

    private func taskValue(_ task: MarkdownListItem.Task?) -> Text {
        switch task {
        case .done: Text("Done")
        case .open: Text("To Do")
        case nil: Text(verbatim: "")
        }
    }
}

private struct MarkdownListMarker: View {
    @Environment(\.appTint) private var appTint
    let list: MarkdownList
    let index: Int
    let task: MarkdownListItem.Task?

    var body: some View {
        if let task {
            Image(systemName: task == .done ? "checkmark.square.fill" : "square")
                .foregroundStyle(task == .done ? appTint : .secondary)
                .accessibilityHidden(true)
        } else if list.ordered {
            Text(verbatim: "\(list.number(at: index)).")
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        } else {
            Text(verbatim: "•")
                .font(.body.weight(.bold))
                .foregroundStyle(appTint)
                .accessibilityHidden(true)
        }
    }
}
