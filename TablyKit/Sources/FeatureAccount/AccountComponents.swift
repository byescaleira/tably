import FeatureCore
import SwiftUI
import TablyDesignSystem

extension View {
    func emailField() -> some View {
        textContentType(.username)
            .autocorrectionDisabled()
            #if os(iOS) || os(visionOS) || os(tvOS)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
            #endif
    }

    func linkField() -> some View {
        textContentType(.URL)
            .autocorrectionDisabled()
            #if os(iOS) || os(visionOS) || os(tvOS)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
            #endif
    }

    func usernameField() -> some View {
        autocorrectionDisabled()
            #if os(iOS) || os(visionOS) || os(tvOS)
                .textInputAutocapitalization(.never)
            #endif
    }
}

struct AccountHeader: View {
    let title: String
    var message: String?

    var body: some View {
        VStack(spacing: .spaceM) {
            TablyAnimationView(.account)
                .frame(maxWidth: .emptyAnimationWidth)
                .accessibilityHidden(true)
            Text(title)
                .font(.titleMedium)
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let message {
                Text(message)
                    .font(.body)
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .textCase(nil)
        .padding(.bottom, .spaceM)
    }
}

struct FieldFooter: View {
    let message: AttributedString
    let error: String?

    init(message: String, error: String?) {
        self.message = AttributedString(message)
        self.error = error
    }

    init(message: AttributedString, error: String?) {
        self.message = message
        self.error = error
    }

    var body: some View {
        if let error {
            Label(error, systemImage: "exclamationmark.circle")
                .foregroundStyle(.negative)
                .onAppear { AccessibilityNotification.Announcement(error).post() }
        } else {
            Text(message)
        }
    }
}

struct LinkPasteField: View {
    let placeholder: String
    @Binding var text: String
    let submit: @MainActor () async -> Void
    let paste: @MainActor (String?) async -> Void

    init(
        _ placeholder: String, text: Binding<String>,
        submit: @escaping @MainActor () async -> Void,
        paste: @escaping @MainActor (String?) async -> Void
    ) {
        self.placeholder = placeholder
        _text = text
        self.submit = submit
        self.paste = paste
    }

    var body: some View {
        TextField(placeholder, text: $text)
            .linkField()
            .submitLabel(.continue)
            .onSubmit { Task { await submit() } }
        #if !os(tvOS)
            PasteButton(payloadType: String.self) { strings in
                Task { await paste(strings.first) }
            }
            .labelStyle(.titleAndIcon)
        #endif
    }
}

struct NoticeFooter: View {
    let notice: String?
    let message: String
    let error: String?

    var body: some View {
        if let notice {
            Label(notice, systemImage: "checkmark.circle")
                .foregroundStyle(.positive)
                .onAppear { AccessibilityNotification.Announcement(notice).post() }
        } else {
            FieldFooter(message: message, error: error)
        }
    }
}
