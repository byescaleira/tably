import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct ContentHeader: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceL) {
            VStack(alignment: .leading, spacing: .spaceM) {
                Text(content.headerTitle)
                    .font(.titleLarge)
                    .accessibilityAddTraits(.isHeader)
                ContentByline()
            }
            .loading(content.isLoading)
            .modifier(LoadingAccessibility(isLoading: content.isLoading, label: "Loading post"))
            ContentFacts()
            ContentActions()
            if let id = content.votablePostID {
                VoteError(id: id)
            }
            TranslationControl(target: .post, showsTranslateButton: false, showsProgress: false)
            SummaryControl(showsAction: false)
        }
    }
}

private struct ContentByline: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let author = content.bylineAuthor {
            Button {
                open(.person(username: author), in: section)
            } label: {
                HStack(spacing: .spaceM) {
                    if !dynamicTypeSize.isAccessibilitySize {
                        Image(systemName: content.authorSymbol)
                            .font(.icon(.l))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(appTint)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: .spaceHairline) {
                        Text(author).font(.rowTitle).foregroundStyle(.primary)
                        BylineDate()
                    }
                    Spacer(minLength: .spaceS)
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: .rowHeight)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(content.authorProfileTitle)
            .accessibilityValue(content.bylineDetails)
        } else {
            BylineDate()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(content.bylineDetails)
        }
    }
}

private struct BylineDate: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: .space2XS) { parts }
        } else {
            HStack(spacing: .spaceS) { parts }
        }
    }

    @ViewBuilder private var parts: some View {
        if let date = content.dateText {
            Text(date).font(.rowDetail).foregroundStyle(.secondary)
        }
        if let edited = content.editedText {
            Chip(edited, color: .secondary)
        }
    }
}

private struct ContentFacts: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        if content.statsText != nil || content.sourceText != nil {
            AdaptiveStack(spacing: .spaceM) {
                if let stats = content.statsText {
                    Text(stats).font(.rowDetail).foregroundStyle(.secondary)
                }
                ContentSource()
            }
        }
    }
}

private struct ContentActions: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            ActionRow {
                if let id = content.votablePostID {
                    VoteControl(id: id, showsError: false)
                }
                if content.showsCommentsAction {
                    HeaderAction(
                        title: content.commentsCountText, symbol: "bubble.left.and.bubble.right"
                    ) {
                        content.showComments()
                    }
                }
            }
            if content.showsPostTools {
                ActionRow {
                    TranslateAction()
                    SummarizeAction()
                }
            }
            #if !os(tvOS)
                if content.votablePostID != nil {
                    RateTipView()
                }
            #endif
        }
    }
}

private struct ActionRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: .spaceS) { content }
            VStack(alignment: .leading, spacing: .spaceS) { content }
        }
    }
}

private struct TranslateAction: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        if content.canTranslate(.post) {
            switch content.translationState(of: .post) {
            case .original:
                HeaderAction(title: content.translateTitle, symbol: "translate") {
                    content.translate(.post)
                }
            case .translating:
                HeaderAction(title: content.translatingLabel, symbol: "translate", isWorking: true)
            case .translated, .failed:
                EmptyView()
            }
        }
    }
}

private struct SummarizeAction: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        if content.canSummarize {
            switch content.summaryState {
            case .idle:
                HeaderAction(title: content.summarizeTitle, symbol: "text.append") {
                    Task { await content.summarize() }
                }
            case .working:
                HeaderAction(
                    title: content.summarizingLabel, symbol: "text.append", isWorking: true)
            case .done, .failed:
                EmptyView()
            }
        }
    }
}

private struct HeaderAction: View {
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let symbol: String
    var isWorking = false
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(HeaderActionLabelStyle(isCompact: dynamicTypeSize.isAccessibilitySize))
                .font(.subheadline.weight(.semibold))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
                .symbolEffect(.pulse, isActive: isWorking && !reduceMotion)
                .padding(.horizontal, .spaceL)
                .frame(maxWidth: .infinity, minHeight: .rowHeight)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .foregroundStyle(isWorking ? AnyShapeStyle(.secondary) : AnyShapeStyle(appTint))
        .disabled(isWorking)
        .surface(in: .capsule, interactive: !isWorking)
    }
}

private struct LoadingAccessibility: ViewModifier {
    let isLoading: Bool
    let label: LocalizedStringKey

    func body(content: Content) -> some View {
        if isLoading {
            content.accessibilityElement(children: .ignore).accessibilityLabel(Text(label))
        } else {
            content
        }
    }
}

private struct ContentSource: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint

    var body: some View {
        if let url = content.sourceURL, let text = content.sourceText {
            #if os(tvOS)
                SourceLabel(text: text, isLink: false)
                    .foregroundStyle(.secondary)
            #else
                Link(destination: url) { SourceLabel(text: text, isLink: true) }
                    .foregroundStyle(appTint)
                    .accessibilityLabel(text)
            #endif
        }
    }
}

private struct SourceLabel: View {
    let text: String
    let isLink: Bool

    var body: some View {
        HStack(spacing: .spaceXS) {
            Image(systemName: "link").imageScale(.small)
            Text(text)
            if isLink {
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.rowDetail.weight(.semibold))
        .frame(minHeight: .rowHeight, alignment: .leading)
        .contentShape(.rect)
    }
}

private struct HeaderActionLabelStyle: LabelStyle {
    let isCompact: Bool

    func makeBody(configuration: Configuration) -> some View {
        if isCompact {
            configuration.title
        } else {
            Label(configuration)
        }
    }
}
