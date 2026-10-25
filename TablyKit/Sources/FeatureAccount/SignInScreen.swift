import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct SignInScreen: View {
    @Environment(SignInModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.close) private var close
    @FocusState private var focus: SignInModel.Field?

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextField("Email", text: $model.email)
                    .emailField()
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = model.field(after: .email) }
                SecureField("Password", text: $model.password)
                    .textContentType(.password)
                    .focused($focus, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { Task { await model.signIn() } }
            } header: {
                AccountHeader(title: model.heading)
            } footer: {
                FieldFooter(message: model.footer, error: model.errorMessage)
            }
            .disabled(model.isBusy)
            Section {
                Button(model.forgotPasswordTitle, systemImage: "key") {
                    navigation.present(model.recoveryRoute)
                }
                #if !os(tvOS)
                    Button(model.signUpTitle, systemImage: "person.badge.plus") {
                        navigation.present(.signUp)
                    }
                #endif
                Button(model.activationLinkTitle, systemImage: "link") { model.openActivation() }
            }
            .disabled(model.isBusy)
        }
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
                    model.title, workingLabel: model.workingLabel, isWorking: model.isBusy,
                    isEnabled: model.canSubmit
                ) {
                    await model.signIn()
                }
            }
        }
        .interactiveDismissDisabled(model.isBusy)
        .onChange(of: model.isSignedIn) {
            if model.isSignedIn { close() }
        }
        .navigationDestination(isPresented: $model.isShowingActivation) {
            if let activation = model.activation {
                ActivationScreen().environment(activation)
            }
        }
        .defaultFocus($focus, .email)
    }
}
