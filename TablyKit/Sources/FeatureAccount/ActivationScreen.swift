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
                LinkPasteField(model.linkPlaceholder, text: $model.link) {
                    await model.activate()
                } paste: {
                    await model.paste($0)
                }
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
        NoticeFooter(
            notice: model.noticeMessage, message: model.footer, error: model.problemMessage)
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
