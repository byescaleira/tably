import FeatureCore
import SwiftUI
import TablyDesignSystem

struct TranslationControl: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let target: TranslationTarget
    var showsTranslateButton = true
    var showsProgress = true

    var body: some View {
        if content.canTranslate(target) {
            switch content.translationState(of: target) {
            case .original:
                if showsTranslateButton {
                    Button {
                        content.translate(target)
                    } label: {
                        TextActionLabel(text: content.translateTitle, systemImage: "translate")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(appTint)
                }
            case .translating:
                if showsProgress {
                    TextActionLabel(text: content.translatingLabel, systemImage: "translate")
                        .symbolEffect(.pulse, isActive: !reduceMotion)
                        .foregroundStyle(.secondary)
                }
            case .translated:
                AdaptiveStack(spacing: .spaceS) {
                    if let source = content.translatedFromText(target) {
                        Chip(source, color: .secondary)
                    }
                    Button {
                        content.showOriginal(target)
                    } label: {
                        Text(content.seeOriginalTitle)
                            .font(.rowDetail.weight(.semibold))
                            .frame(minHeight: .rowHeight, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(appTint)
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

struct TextActionLabel: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.rowDetail.weight(.semibold))
            .frame(minHeight: .rowHeight, alignment: .leading)
            .contentShape(.rect)
    }
}
