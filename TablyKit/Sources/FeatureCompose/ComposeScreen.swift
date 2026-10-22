import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct ComposeScreen: View {
    @Environment(ComposeModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.close) private var close
    @FocusState private var focus: ComposeModel.Field?

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Group {
            if model.isOriginalMissing {
                ComposeLoadFailure()
            } else {
                Form {
                    if model.showsPostFields {
                        ComposeTitleSection(focus: $focus)
                        ComposeSourceSection(focus: $focus)
                    }
                    ComposeBodySection(focus: $focus)
                    ComposePreviewSection()
                    if model.showsTabNewsDraft {
                        TabNewsDraftSection()
                    }
                    DiscardDraftSection()
                }
            }
        }
        .disabled(model.isLocked)
        .loading(model.isLoadingOriginal)
        .formStyle(.grouped)
        .fontDesign(.rounded)
        .readableWidth()
        .navigationTitle(model.screenTitle)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .dismissKeyboardOnScroll()
        .toolbar { ComposeToolbar() }
        .interactiveDismissDisabled(model.isSending)
        .task {
            await model.start()
            focus = model.initialFocus
        }
        .task(id: model.textKey) { await model.textChanged() }
        .onChange(of: model.requestedFocus) {
            guard let requested = model.requestedFocus else { return }
            focus = requested
            model.requestedFocus = nil
        }
        .onDisappear { Task { await model.saveDraft() } }
        .onChange(of: model.isSent) {
            guard model.isSent else { return }
            close()
            if model.wantsDrafts { navigation.openIfNeeded(.tabNewsDrafts, in: .account) }
        }
        .sensoryFeedback(.success, trigger: model.isShowingSavedGuide) { _, isShowing in isShowing }
        .sheet(isPresented: $model.isConfirmingDiscard) { DiscardDraftGuide().environment(model) }
        .sheet(isPresented: $model.isShowingSavedGuide, onDismiss: model.savedGuideDismissed) {
            SavedDraftGuide().environment(model)
        }
    }
}

private struct SavedDraftGuide: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Done") { model.chooseAfterSaving(showingDrafts: false) },
            secondary: GuideAction("See Drafts") { model.chooseAfterSaving(showingDrafts: true) }
        ) {
            GuidePage(verbatim: model.savedGuideTitle, message: model.savedGuideMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}

private struct ComposeLoadFailure: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                EmptyStateView(
                    title: model.loadFailureTitle, description: model.loadFailureMessage,
                    actionTitle: model.retryTitle,
                    action: { Task { await model.retryOriginal() } }
                ) {
                    DraftRowLabel(title: model.exampleTitle, detail: model.exampleDetails)
                }
                .frame(maxWidth: .readableColumn)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(.groupedBackground)
    }
}

private struct ComposeToolbar: ToolbarContent {
    @Environment(ComposeModel.self) private var model
    @Environment(\.close) private var close

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", systemImage: "xmark") { close() }
                .tint(Color.primary)
                .disabled(model.isSending)
        }
        ToolbarItem(placement: .confirmationAction) {
            ProgressButton(
                model.sendTitle, systemImage: model.sendSymbol, workingLabel: model.sendingLabel,
                isWorking: model.isPublishing, isEnabled: model.canSend
            ) {
                await model.send()
            }
        }
    }
}

private struct ComposeTitleSection: View {
    @Environment(ComposeModel.self) private var model
    var focus: FocusState<ComposeModel.Field?>.Binding

    var body: some View {
        @Bindable var model = model
        Section {
            TextField(model.titleFieldTitle, text: $model.title, axis: .vertical)
                .lineLimit(1...4)
                .submitLabel(.next)
                .focused(focus, equals: .title)
        } header: {
            Text(model.titleFieldTitle).sectionTitle()
        } footer: {
            if let error = model.titleError {
                FieldFooter(message: "", error: error)
            }
        }
    }
}

private struct ComposeSourceSection: View {
    @Environment(ComposeModel.self) private var model
    var focus: FocusState<ComposeModel.Field?>.Binding

    var body: some View {
        @Bindable var model = model
        Section {
            TextField(model.sourcePlaceholder, text: $model.sourceURL)
                .sourceField()
                .submitLabel(.next)
                .focused(focus, equals: .source)
                .onSubmit { focus.wrappedValue = .body }
                .accessibilityLabel(model.sourceFieldTitle)
        } header: {
            Text(model.sourceFieldTitle).sectionTitle()
        } footer: {
            FieldFooter(message: model.sourceFooter, error: model.sourceError)
        }
    }
}

private struct ComposeBodySection: View {
    @Environment(ComposeModel.self) private var model
    var focus: FocusState<ComposeModel.Field?>.Binding

    var body: some View {
        @Bindable var model = model
        Section {
            TextField(model.bodyPlaceholder, text: $model.body, axis: .vertical)
                .lineLimit(6...20)
                .focused(focus, equals: .body)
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
            FieldFooter(message: model.footerText, error: model.errorMessage)
        }
    }
}

private struct ComposePreviewSection: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        if let preview = model.preview {
            Section {
                MarkdownView(preview)
            } header: {
                Text(model.previewTitle).sectionTitle()
            }
        }
    }
}

private struct TabNewsDraftSection: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        Section {
            FormActionRow(
                title: model.saveToTabNewsTitle, systemImage: "tray.and.arrow.up",
                workingLabel: model.savingToTabNewsLabel, isEnabled: model.canSaveToTabNews,
                isWorking: model.isSavingToTabNews
            ) {
                await model.saveToTabNews()
            }
        } footer: {
            Text(model.saveToTabNewsFooter)
        }
    }
}

private struct DiscardDraftSection: View {
    @Environment(ComposeModel.self) private var model

    var body: some View {
        if model.hasSavedDraft {
            Section {
                Button(model.discardDraftTitle, systemImage: "trash", role: .destructive) {
                    model.confirmDiscard()
                }
            }
        }
    }
}

private struct FormActionRow: View {
    @Environment(\.appTint) private var appTint
    let title: String
    let systemImage: String
    let workingLabel: String
    let isEnabled: Bool
    let isWorking: Bool
    let action: () async -> Void

    var body: some View {
        Button {
            Task { await action() }
        } label: {
            HStack(spacing: .spaceS) {
                Label {
                    Text(title).foregroundStyle(isEnabled ? Color.primary : Color.secondary)
                } icon: {
                    Image(systemName: systemImage)
                        .foregroundStyle(isEnabled ? appTint : Color.secondary)
                }
                Spacer(minLength: 0)
                if isWorking {
                    ProgressView().accessibilityLabel(workingLabel)
                }
            }
        }
        .disabled(!isEnabled || isWorking)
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

extension View {
    fileprivate func sourceField() -> some View {
        #if os(iOS)
            self
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        #else
            self.autocorrectionDisabled()
        #endif
    }
}
