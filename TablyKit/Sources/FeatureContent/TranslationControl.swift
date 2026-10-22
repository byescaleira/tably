import FeatureCore
import SwiftUI
import TablyDesignSystem

struct TranslationControl: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let target: TranslationTarget
    var showsTranslateButton = true

    var body: some View {
        if content.canTranslate(target) {
            switch content.translationState(of: target) {
            case .original:
                if showsTranslateButton {
                    Button {
                        content.translate(target)
                    } label: {
                        TranslationLabel(text: content.translateTitle)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(appTint)
                }
            case .translating:
                TranslationLabel(text: content.translatingLabel)
                    .symbolEffect(.pulse, isActive: !reduceMotion)
                    .foregroundStyle(.secondary)
            case .translated:
                AdaptiveStack(spacing: .spaceS) {
                    if let source = content.translatedFromText(target) {
                        Chip(source, color: .secondary)
                    }
                    Button(content.seeOriginalTitle) { content.showOriginal(target) }
                        .buttonStyle(.plain)
                        .font(.rowDetail.weight(.semibold))
                        .foregroundStyle(appTint)
                        .frame(minHeight: .rowHeight)
                }
            case .failed:
                VStack(alignment: .leading, spacing: .space2XS) {
                    Text(content.translationFailureText(target))
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                    RetryButton { content.translate(target) }
                }
            }
        }
    }
}

private struct TranslationLabel: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "translate")
            .font(.rowDetail.weight(.semibold))
            .frame(minHeight: .rowHeight, alignment: .leading)
            .contentShape(.rect)
    }
}
