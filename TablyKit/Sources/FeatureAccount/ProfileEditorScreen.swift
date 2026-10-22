import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct ProfileEditorScreen: View {
    @Environment(ProfileEditorModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.close) private var close
    @FocusState private var focus: ProfileEditorModel.Field?

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                LabeledContent {
                    CharacterCounter(text: model.usernameCounter, label: model.usernameCounterLabel)
                } label: {
                    TextField(model.usernameTitle, text: $model.username)
                        .usernameField()
                        .focused($focus, equals: .username)
                        .submitLabel(.next)
                        .onSubmit { focus = model.field(after: .username) }
                }
            } header: {
                Text(model.usernameTitle).sectionTitle()
            } footer: {
                FieldFooter(message: model.usernameFooter, error: model.usernameError)
            }
            Section {
                TextField(model.bioTitle, text: $model.bio, axis: .vertical)
                    .lineLimit(4...12)
                CharacterCounter(text: model.bioCounter, label: model.bioCounterLabel)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } header: {
                Text(model.bioTitle).sectionTitle()
            } footer: {
                FieldFooter(message: model.bioFooter, error: model.bioError)
            }
            if let preview = model.preview {
                Section {
                    MarkdownView(preview)
                } header: {
                    Text(model.previewTitle).sectionTitle()
                }
            }
            Section {
                TextField(model.emailTitle, text: $model.email)
                    .emailField()
                    .focused($focus, equals: .email)
                Toggle(model.notificationsTitle, isOn: $model.notifications)
            } header: {
                Text(model.emailTitle).sectionTitle()
            } footer: {
                FieldFooter(
                    message: model.emailSectionFooter,
                    error: model.emailError ?? model.problemMessage)
            }
            Section {
                Button(model.changePasswordTitle, systemImage: "key") {
                    navigation.present(.recovery(email: model.accountEmail))
                }
            }
        }
        .disabled(model.isBusy)
        .formStyle(.grouped)
        .fontDesign(.rounded)
        .readableWidth()
        .navigationTitle(model.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .dismissKeyboardOnScroll()
        .navigationBarBackButtonHidden(model.hasChanges || model.isBusy)
        .toolbar {
            if model.hasChanges {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") {
                        if model.requestDiscard() { close() }
                    }
                    .disabled(model.isBusy)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.saveTitle, systemImage: "checkmark", workingLabel: model.savingLabel,
                    isWorking: model.isBusy, isEnabled: model.canSave
                ) {
                    await model.save()
                }
            }
        }
        .task(id: model.bio) { await model.previewBio() }
        .onChange(of: model.isSaved) {
            if model.isSaved { close() }
        }
        .sheet(isPresented: $model.isConfirmingDiscard) { DiscardGuide().environment(model) }
        .navigationDestination(isPresented: $model.isShowingConfirmation) {
            EmailConfirmationScreen().environment(model)
        }
    }
}

private struct CharacterCounter: View {
    let text: String
    let label: String

    var body: some View {
        Text(text)
            .font(.rowDetail)
            .foregroundStyle(.secondary)
            .monospacedDigit()
            .accessibilityLabel(label)
    }
}

private struct DiscardGuide: View {
    @Environment(ProfileEditorModel.self) private var model
    @Environment(\.close) private var close

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Discard") {
                model.isConfirmingDiscard = false
                close()
            },
            secondary: GuideAction("Keep Editing") { model.isConfirmingDiscard = false }
        ) {
            GuidePage(verbatim: model.discardTitle, message: model.discardMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}

private struct EmailConfirmationScreen: View {
    @Environment(ProfileEditorModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                LinkPasteField(model.confirmationPlaceholder, text: $model.link) {
                    await model.confirmEmail()
                } paste: {
                    await model.paste($0)
                }
            } header: {
                AccountHeader(
                    title: model.confirmationHeading, message: model.confirmationInstructions)
            } footer: {
                NoticeFooter(
                    notice: model.resentMessage, message: model.confirmationFooter,
                    error: model.emailError ?? model.problemMessage)
            }
            if model.isLinkExpired {
                Section {
                    Button(model.resendTitle, systemImage: "envelope") {
                        Task { await model.sendAnotherLink() }
                    }
                }
            }
        }
        .disabled(model.isBusy)
        .formStyle(.grouped)
        .fontDesign(.rounded)
        .readableWidth()
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .dismissKeyboardOnScroll()
        .navigationBarBackButtonHidden(model.isBusy)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.confirmTitle, workingLabel: model.confirmingLabel,
                    isWorking: model.isBusy, isEnabled: model.canConfirm
                ) {
                    await model.confirmEmail()
                }
            }
        }
    }
}
