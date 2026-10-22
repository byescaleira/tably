import FeatureCore
import SwiftUI
import TablyDesignSystem

public struct SignUpScreen: View {
    @Environment(SignUpModel.self) private var model
    @Environment(\.close) private var close
    @FocusState private var focus: SignUpModel.Field?

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                LabeledContent {
                    Text(model.usernameCounter)
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .accessibilityLabel(model.usernameCounterLabel)
                } label: {
                    TextField("Username", text: $model.username)
                        .usernameField()
                        .focused($focus, equals: .username)
                        .submitLabel(.next)
                        .onSubmit { focus = model.field(after: .username) }
                }
            } header: {
                AccountHeader(title: model.heading)
            } footer: {
                FieldFooter(message: model.usernameFooter, error: model.usernameError)
            }
            Section {
                TextField("Email", text: $model.email)
                    .emailField()
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = model.field(after: .email) }
                SecureField("Password", text: $model.password)
                    .textContentType(.newPassword)
                    .focused($focus, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { Task { await model.signUp() } }
            } footer: {
                FieldFooter(message: model.credentialsFooter, error: model.credentialsError)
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
                    model.title, workingLabel: model.workingLabel, isWorking: model.isBusy,
                    isEnabled: model.canSubmit
                ) {
                    await model.signUp()
                }
            }
        }
        .interactiveDismissDisabled(model.isBusy || model.isAwaitingActivation)
        .navigationDestination(isPresented: $model.isShowingActivation) {
            if let activation = model.activation {
                ActivationScreen().environment(activation)
            }
        }
        .defaultFocus($focus, .username)
    }
}
