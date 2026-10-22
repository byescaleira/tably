import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct RecoveryScreen: View {
    @Environment(RecoveryModel.self) private var model
    @Environment(\.close) private var close
    @FocusState private var isEmailFocused: Bool

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextField("Email", text: $model.email)
                    .emailField()
                    .focused($isEmailFocused)
                    .submitLabel(.send)
                    .onSubmit { Task { await model.requestLink() } }
            } header: {
                AccountHeader(title: model.heading)
            } footer: {
                FieldFooter(message: model.emailFooter, error: model.problemMessage)
            }
            Section {
                Button(model.haveLinkTitle, systemImage: "link") { model.openLink() }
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
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark") { close() }
                    .tint(Color.primary)
                    .disabled(model.isBusy)
            }
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.sendTitle, workingLabel: model.sendingLabel, isWorking: model.isBusy,
                    isEnabled: model.canRequest
                ) {
                    await model.requestLink()
                }
            }
        }
        .interactiveDismissDisabled(model.isBusy)
        .navigationDestination(isPresented: $model.isShowingLink) {
            RecoveryLinkScreen().environment(model)
        }
        .onChange(of: model.isSignedIn) {
            if model.isSignedIn { close() }
        }
        .onChange(of: model.isShowingLink) {
            if !model.isShowingLink && !model.hasEmail { isEmailFocused = true }
        }
    }
}

private struct RecoveryLinkScreen: View {
    @Environment(RecoveryModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                LinkPasteField(model.linkPlaceholder, text: $model.link) {
                    model.continueWithLink()
                } paste: {
                    model.paste($0)
                }
            } header: {
                AccountHeader(title: model.linkHeading, message: model.linkInstructions)
            } footer: {
                FieldFooter(message: model.linkFooter, error: model.problemMessage)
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
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.continueTitle, workingLabel: model.sendingLabel,
                    isWorking: model.isBusy, isEnabled: model.canContinue
                ) {
                    model.continueWithLink()
                }
            }
        }
        .navigationBarBackButtonHidden(model.isBusy)
        .navigationDestination(isPresented: $model.isShowingPassword) {
            NewPasswordScreen().environment(model)
        }
    }
}

private struct NewPasswordScreen: View {
    @Environment(RecoveryModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation
    @FocusState private var isFocused: Bool

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                SecureField(model.passwordPlaceholder, text: $model.password)
                    .textContentType(.newPassword)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit { Task { await model.savePassword() } }
            } header: {
                AccountHeader(title: model.passwordHeading)
            } footer: {
                NoticeFooter(
                    notice: model.noticeMessage, message: model.passwordFooter,
                    error: model.problemMessage)
            }
            if model.offersSignIn {
                Section {
                    Button(model.signInTitle, systemImage: "person.crop.circle") {
                        navigation.present(.signIn)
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
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ProgressButton(
                    model.saveTitle, workingLabel: model.savingLabel, isWorking: model.isBusy,
                    isEnabled: model.canSave && !model.offersSignIn
                ) {
                    await model.savePassword()
                }
            }
        }
        .navigationBarBackButtonHidden(model.isBusy || model.offersSignIn)
        .defaultFocus($isFocused, true)
    }
}
