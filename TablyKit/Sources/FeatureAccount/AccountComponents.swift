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
}

struct AccountHeader: View {
    let title: String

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
        }
        .frame(maxWidth: .infinity)
        .textCase(nil)
        .padding(.bottom, .spaceM)
    }
}

struct FieldFooter: View {
    let message: String
    let error: String?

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
