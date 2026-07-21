import SwiftUI
import Cosmos
import TablyDomain

/// A compose surface for replying to the root post, built from Cosmos atoms.
/// A "Nova resposta" label (`.subheadline` in the theme's secondary color)
/// heads a ``CosmosTextEditor`` (multiline ``CosmosTextField`` fallback on
/// tvOS/watchOS) and an "Enviar" ``CosmosButton`` that dispatches the
/// ``CreateContentBody`` via the view-model. The body's `parentId` is wired by
/// the view-model's caller when constructing the body; this view only gathers
/// text and dispatches.
public struct ComposeView: View {
    let viewModel: ContentViewModel
    @State private var bodyText: String = ""
    @State private var parentId: UUID?
    @Environment(\.cosmosTheme) private var theme

    public init(viewModel: ContentViewModel, parentId: UUID? = nil) {
        self.viewModel = viewModel
        _parentId = State(initialValue: parentId)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: CosmosSpacingTokens.small) {
            CosmosText(verbatim: "Nova resposta")
                .cosmosTextStyle(.subheadline)
                .foregroundStyle(theme.colors.secondary)
            #if !os(tvOS) && !os(watchOS)
            CosmosTextEditor(text: $bodyText)
                .frame(minHeight: 80)
            #else
            CosmosTextField(text: $bodyText, axis: .vertical) {
                CosmosText(verbatim: "Nova resposta")
            }
            .frame(minHeight: 80)
            #endif
            CosmosButton {
                let body = CreateContentBody(parentId: parentId, body: bodyText)
                Task { await viewModel.compose(body) }
            } label: {
                CosmosText(verbatim: "Enviar")
            }
            .cosmosButtonStyle(.primary)
            .cosmosEnabled(
                !bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && viewModel.state.phase != .submitting
            )
        }
    }
}