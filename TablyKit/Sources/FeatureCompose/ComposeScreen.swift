import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct ComposeScreen: View {
    @Environment(ComposeModel.self) private var model
    @Environment(\.close) private var close
    @FocusState private var isFocused: Bool

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextField(model.bodyPlaceholder, text: $model.body, axis: .vertical)
                    .lineLimit(6...20)
                    .focused($isFocused)
                    .accessibilityLabel(model.bodyTitle)
                    .accessibilityHint(model.bodyHint)
                if let counter = model.counter {
                    CharacterCounter(
                        text: counter, label: model.counterLabel, isOverLimit: model.isBodyTooLong
                    )
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } header: {
                ComposeHeader()
            } footer: {
                FieldFooter(message: model.footer, error: model.errorMessage)
            }
            if let preview = model.preview {
                Section {
                    MarkdownView(preview)
                } header: {
                    Text(model.previewTitle).sectionTitle()
                }
            }
            if model.hasSavedDraft {
                Section {
                    Button(model.discardDraftTitle, systemImage: "trash", role: .destructive) {
                        model.confirmDiscard()
                    }
                }
            }
        }
        .disabled(model.isSending)
        .formStyle(.grouped)
        .fontDesign(.rounded)
        .readableWidth()
        .navigationTitle(model.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .dismissKeyboardOnScroll()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark") { close() }
                    .tint(Color.primary)
                    .disabled(model.isSending)
            }
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.sendTitle, systemImage: "paperplane", workingLabel: model.sendingLabel,
                    isWorking: model.isSending, isEnabled: model.canSend
                ) {
                    await model.send()
                }
            }
        }
        .task {
            await model.start()
            isFocused = !model.hasText
        }
        .task(id: model.body) { await model.bodyChanged() }
        .onDisappear { Task { await model.saveDraft() } }
        .onChange(of: model.isSent) {
            if model.isSent { close() }
        }
        .sheet(isPresented: $model.isConfirmingDiscard) { DiscardDraftGuide().environment(model) }
    }
}

private struct ComposeHeader: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            if let context = model.context {
                Text(context)
                    .font(.rowDetail)
                    .foregroundStyle(Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(model.bodyTitle).sectionTitle()
        }
    }
}

private struct DiscardDraftGuide: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Discard") { Task { await model.discard() } },
            secondary: GuideAction("Keep Editing") { model.isConfirmingDiscard = false }
        ) {
            GuidePage(verbatim: model.discardTitle, message: model.discardMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}
