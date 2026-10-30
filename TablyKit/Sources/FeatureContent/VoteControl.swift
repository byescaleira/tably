import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain
import TipKit

struct VoteControl: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: String
    var isCompact = false
    var showsError = true

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            VoteButtons(id: id, isCompact: isCompact)
                .animation(reduceMotion ? nil : .snappy, value: content.tabcoins(of: id))
                .modifier(VoteSurface(isOn: !isCompact, isInteractive: content.canVote(on: id)))
            if !isCompact && showsError {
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
                VoteButton(id: id, direction: .up, isCompact: isCompact)
            }
            Text(content.tabcoinsCountText(on: id, isCompact: isCompact))
                .font(isCompact ? .rowDetail.weight(.semibold) : .subheadline.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .contentTransition(.numericText(value: Double(content.tabcoins(of: id))))
                .foregroundStyle(isCompact ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                .padding(.horizontal, isCompact || content.canVote(on: id) ? 0 : .spaceL)
                .frame(minHeight: isCompact ? nil : .rowHeight)
                .accessibilityLabel(content.tabcoinsText(on: id))
                .accessibilityHidden(content.canVote(on: id))
            if content.canVote(on: id) {
                VoteButton(id: id, direction: .down, isCompact: isCompact)
            }
        }
    }
}

private struct VoteSurface: ViewModifier {
    let isOn: Bool
    let isInteractive: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.surface(in: .capsule, interactive: isInteractive)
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
    let isCompact: Bool

    var body: some View {
        Button {
            #if !os(tvOS)
                RateTip().invalidate(reason: .actionPerformed)
            #endif
            Task { await content.vote(on: id, direction) }
        } label: {
            Image(systemName: direction.symbol)
                .font(isCompact ? .footnote.weight(.semibold) : .subheadline.weight(.bold))
                .symbolEffect(.bounce, value: content.tabcoins(of: id))
                .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, isCompact ? -.spaceM : 0)
        .foregroundStyle(appTint)
        .modifier(VoteConfettiSource(id: id, isOn: direction == .up))
        .disabled(content.isSendingVote(on: id))
        .accessibilityLabel(direction.title)
        .accessibilityValue(content.tabcoinsText(on: id))
    }
}

private struct VoteConfettiSource: ViewModifier {
    let id: String
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.confettiSource(id)
        } else {
            content
        }
    }
}
