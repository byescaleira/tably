import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct VoteControl: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: String
    var isCompact = false

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            VoteButtons(id: id, isCompact: isCompact)
                .animation(reduceMotion ? nil : .snappy, value: content.tabcoins(of: id))
                .modifier(VoteSurface(isOn: !isCompact && content.canVote(on: id)))
            if !isCompact {
                VoteError(id: id)
            }
        }
    }
}

struct VoteError: View {
    @Environment(ContentModel.self) private var content
    let id: String

    var body: some View {
        if let error = content.voteErrorText(on: id) {
            Text(error)
                .font(.rowDetail)
                .foregroundStyle(.negative)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct VoteButtons: View {
    @Environment(ContentModel.self) private var content
    let id: String
    let isCompact: Bool

    var body: some View {
        HStack(spacing: .space2XS) {
            if content.canVote(on: id) {
                VoteButton(id: id, direction: .up)
            }
            Text(content.tabcoinsCountText(on: id, isCompact: isCompact))
                .font(.rowDetail.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(content.tabcoins(of: id))))
                .foregroundStyle(.secondary)
                .accessibilityLabel(content.tabcoinsText(on: id))
                .accessibilityHidden(content.canVote(on: id))
            if content.canVote(on: id) {
                VoteButton(id: id, direction: .down)
            }
        }
    }
}

private struct VoteSurface: ViewModifier {
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.surface(in: .capsule, interactive: true)
        } else {
            content
        }
    }
}

private struct VoteButton: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    let id: String
    let direction: VoteDirection

    var body: some View {
        Button {
            Task { await content.vote(on: id, direction) }
        } label: {
            Image(systemName: direction.symbol)
                .font(.footnote.weight(.semibold))
                .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(appTint)
        .disabled(content.isSendingVote(on: id))
        .accessibilityLabel(direction.title)
        .accessibilityValue(content.tabcoinsText(on: id))
    }
}
