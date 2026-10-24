import FeatureCore
import SwiftUI
import TablyDesignSystem

struct ComposeBodyEditor: View {
    @Environment(ComposeModel.self) private var model
    @Environment(\.appTint) private var appTint
    var focus: FocusState<ComposeModel.Field?>.Binding

    var body: some View {
        #if os(tvOS)
            @Bindable var model = model
            TextField(model.bodyPlaceholder, text: $model.body, axis: .vertical)
                .lineLimit(6...20)
                .focused(focus, equals: .body)
                .accessibilityLabel(model.bodyTitle)
        #else
            @Bindable var editor = model.editor
            TextEditor(
                text: Binding(get: { editor.text }, set: { model.editBody($0) }),
                selection: $editor.selection
            )
            .frame(minHeight: .editorHeight, maxHeight: .editorMaxHeight)
            .padding(.horizontal, -.space2XS)
            .scrollContentBackground(.hidden)
            .focused(focus, equals: .body)
            .accessibilityLabel(model.bodyTitle)
            .accessibilityHint(model.bodyHint)
            .overlay(alignment: .topLeading) {
                if model.body.isEmpty {
                    Text(model.bodyPlaceholder)
                        .foregroundStyle(.tertiary)
                        .padding(.top, .spaceS)
                        .padding(.leading, .space2XS)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .onChange(of: appTint, initial: true) { model.editor.use(tint: appTint) }
        #endif
    }
}

#if !os(tvOS)
    struct ComposeShortcutsSection: View {
        @Environment(ComposeModel.self) private var model

        var body: some View {
            Section {
                ForEach(model.shortcuts) { shortcut in
                    Button {
                        model.insert(shortcut)
                    } label: {
                        ShortcutRow(
                            title: model.title(of: shortcut),
                            systemImage: ComposeModel.symbol(of: shortcut),
                            syntax: shortcut.syntax)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(model.shortcutHint)
                }
            } header: {
                Text(model.shortcutsTitle).sectionTitle()
            } footer: {
                Text(model.shortcutsFooter)
            }
        }
    }

    private struct ShortcutRow: View {
        @Environment(\.appTint) private var appTint
        let title: String
        let systemImage: String
        let syntax: String

        var body: some View {
            AdaptiveRow(spacing: .spaceM) {
                Label {
                    Text(title).foregroundStyle(Color.primary)
                } icon: {
                    Image(systemName: systemImage).foregroundStyle(appTint)
                }
                Spacer(minLength: 0)
                Text(verbatim: syntax)
                    .font(.rowDetail.monospaced())
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
    }
#endif
