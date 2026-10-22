import FeatureCore
import SwiftUI
import TablyDesignSystem

struct ActivationScreen: View {
    @Environment(ActivationModel.self) private var model
    @Environment(\.close) private var close

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextField(model.linkPlaceholder, text: $model.link)
                    .linkField()
                    .onSubmit { Task { await model.activate() } }
                #if !os(tvOS)
                    PasteButton(payloadType: String.self) { strings in
                        Task { await model.paste(strings.first) }
                    }
                    .labelStyle(.titleAndIcon)
                #endif
            } header: {
                AccountHeader(title: model.heading, message: model.instructions)
            } footer: {
                ActivationFooter()
            }
            .disabled(model.isBusy)
            ActivationActions()
        }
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
                    model.activateTitle, workingLabel: model.workingLabel,
                    isWorking: model.isBusy, isEnabled: model.canActivate
                ) {
                    await model.activate()
                }
            }
        }
        .navigationBarBackButtonHidden(model.isBusy)
        .interactiveDismissDisabled(model.isBusy)
        .onChange(of: model.isSignedIn) {
            if model.isSignedIn { close() }
        }
    }
}

private struct ActivationFooter: View {
    @Environment(ActivationModel.self) private var model

    var body: some View {
        if let notice = model.noticeMessage {
            Label(notice, systemImage: "checkmark.circle")
                .foregroundStyle(.positive)
                .onAppear { AccessibilityNotification.Announcement(notice).post() }
        } else {
            FieldFooter(message: model.footer, error: model.problemMessage)
        }
    }
}

private struct ActivationActions: View {
    @Environment(ActivationModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if model.offersSignIn {
            Section {
                Button(model.signInTitle, systemImage: "person.crop.circle") { dismiss() }
            }
        } else if model.hasCredentials {
            Section {
                if model.isLinkExpired {
                    Button(model.newLinkTitle, systemImage: "envelope") {
                        Task { await model.signInWithoutLink() }
                    }
                }
                Button(model.browserTitle, systemImage: "safari") {
                    Task { await model.signInWithoutLink() }
                }
            }
            .disabled(model.isBusy)
        }
    }
}
