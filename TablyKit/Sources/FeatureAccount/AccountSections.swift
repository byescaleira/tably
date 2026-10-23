import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

#if os(tvOS)
    import DeviceDiscoveryUI
    import Network
#endif

public struct AccountTopSections: View {
    @Environment(AccountModel.self) private var account

    public init() {}

    public var body: some View {
        switch account.phase {
        case .signedOut:
            Section {
                #if os(tvOS)
                    TVAccountInvitation()
                #else
                    AccountInvitation()
                #endif
            }
        case .loading:
            Section {
                AccountCard().loading(true).disabled(true)
            }
        case .failed:
            Section {
                AccountFailure()
            }
        case .signedIn:
            Section {
                AccountCard()
            }
            #if !os(tvOS)
                AccountActivitySection()
            #endif
        }
    }
}

public struct AccountBottomSections: View {
    @Environment(AccountModel.self) private var account
    @Environment(\.open) private var open

    public init() {}

    public var body: some View {
        if case .signedIn = account.phase {
            Section {
                #if !os(tvOS)
                    AccountLinkRow(account.editTitle, symbol: "pencil", color: .retroDenim) {
                        open(.editProfile, in: .account)
                    }
                #endif
                AccountActionRow(
                    account.signOutTitle, symbol: "rectangle.portrait.and.arrow.right",
                    color: .retroBrown
                ) {
                    account.confirmSignOut()
                }
                #if !os(tvOS)
                    AccountActionRow(
                        account.deleteTitle, symbol: "trash", color: .negative,
                        titleColor: .negative
                    ) {
                        account.confirmDeletion()
                    }
                #endif
            } header: {
                Text(account.accountSectionTitle)
            }
        }
    }
}

public struct AccountGuides: ViewModifier {
    @Environment(AccountModel.self) private var account

    public init() {}

    public func body(content: Content) -> some View {
        @Bindable var account = account
        content
            .sheet(isPresented: $account.isConfirmingSignOut) { SignOutGuide() }
            .sheet(isPresented: $account.isConfirmingDeletion) { DeletionGuide() }
    }
}

private struct AccountCard: View {
    @Environment(AccountModel.self) private var account
    @Environment(\.open) private var open
    @Environment(\.appTint) private var appTint

    var body: some View {
        Button {
            if let username = account.username { open(.person(username: username), in: .account) }
        } label: {
            HStack(spacing: .spaceM) {
                Image(systemName: account.session.accountSymbol)
                    .resizable()
                    .scaledToFit()
                    .frame(width: .badgeL, height: .badgeL)
                    .foregroundStyle(appTint)
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text(account.username ?? account.title).font(.rowTitle)
                    if let balance = account.balanceText {
                        Text(balance).font(.rowDetail).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: .spaceS)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, .space2XS)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(account.cardAccessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }
}

#if !os(tvOS)
    private struct AccountActivitySection: View {
        @Environment(AccountModel.self) private var account
        @Environment(TablyNavigation.self) private var navigation
        @Environment(\.open) private var open

        var body: some View {
            Section {
                AccountLinkRow(
                    account.newPostTitle, symbol: "square.and.pencil", color: .retroOrange
                ) {
                    navigation.present(.compose(.newPost))
                }
                AccountLinkRow(account.draftsTitle, symbol: "tray", color: .retroTeal) {
                    open(.tabNewsDrafts, in: .account)
                }
            } header: {
                Text(account.activityTitle)
            }
        }
    }
#endif

private struct AccountActionRow: View {
    let title: String
    let symbol: String
    let color: Color
    let titleColor: Color
    let action: () -> Void

    init(
        _ title: String, symbol: String, color: Color, titleColor: Color = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.titleColor = titleColor
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            IconRow(verbatim: title, symbol: symbol, color: color, titleColor: titleColor)
        }
        .buttonStyle(.plain)
    }
}

private struct AccountLinkRow: View {
    let title: String
    let symbol: String
    let color: Color
    let action: () -> Void

    init(_ title: String, symbol: String, color: Color, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: .spaceM) {
                IconRow(verbatim: title, symbol: symbol, color: color)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

#if !os(tvOS)
    private struct AccountInvitation: View {
        @Environment(AccountModel.self) private var account
        @Environment(TablyNavigation.self) private var navigation

        var body: some View {
            VStack(spacing: .spaceM) {
                TablyAnimationView(.account)
                    .frame(height: .badgeL * 2)
                    .accessibilityHidden(true)
                VStack(spacing: .space2XS) {
                    Text(account.invitationTitle).font(.titleMedium)
                    Text(account.invitationMessage).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                VStack(spacing: .spaceS) {
                    Button(account.signInTitle) { navigation.present(.signIn) }
                        .primaryButton()
                    Button(account.signUpTitle) { navigation.present(.signUp) }
                        .buttonStyle(.borderless)
                        .font(.buttonLabel)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, .spaceM)
        }
    }
#endif

#if os(tvOS)
    private struct TVAccountInvitation: View {
        @Environment(AccountModel.self) private var account
        @Environment(\.devicePickerSupports) private var devicePickerSupports

        var body: some View {
            @Bindable var account = account
            VStack(spacing: .spaceM) {
                VStack(spacing: .space2XS) {
                    Text(account.invitationTitle).font(.titleMedium)
                    Text(account.invitationMessage).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                Button {
                    account.pickDevice(
                        isSupported: devicePickerSupports(
                            .applicationService(name: SessionTransferEndpoint.service),
                            parameters: { .applicationService }))
                } label: {
                    if account.isPairing {
                        ProgressView().accessibilityLabel(account.pairingLabel)
                    } else {
                        Text(account.pairTitle)
                    }
                }
                .primaryButton()
                .disabled(account.isPairing)
                if let message = account.pairingErrorMessage {
                    Label(message, systemImage: "exclamationmark.circle")
                        .foregroundStyle(.negative)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, .spaceM)
            .fullScreenCover(isPresented: $account.isPickingDevice) {
                DevicePicker(
                    .applicationService(name: SessionTransferEndpoint.service),
                    onSelect: { endpoint in
                        Task { await account.pair(with: SessionTransferEndpoint(endpoint)) }
                    },
                    label: { Text(account.pairTitle) },
                    fallback: {
                        Text(account.pairingUnavailable)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.groupedBackground)
                    },
                    parameters: { .applicationService })
            }
        }
    }
#endif

private struct AccountFailure: View {
    @Environment(AccountModel.self) private var account

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Text(account.failureTitle).font(.rowTitle)
            Text(account.failureMessage).font(.rowDetail).foregroundStyle(.secondary)
            RetryButton { Task { await account.retry() } }
        }
        .padding(.vertical, .space2XS)
    }
}

private struct SignOutGuide: View {
    @Environment(AccountModel.self) private var account

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Sign Out") { Task { await account.signOut() } },
            secondary: GuideAction("Cancel") { account.cancelSignOut() }
        ) {
            GuidePage(verbatim: account.signOutGuideTitle, message: account.signOutGuideMessage) {
                TablyAnimationView(.account)
            }
        }
    }
}

struct DeletionGuide: View {
    @Environment(AccountModel.self) private var account
    @Environment(\.openURL) private var openURL

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Write Email", isEnabled: account.deletionURL != nil) {
                if let url = account.deletionURL { openURL(url) }
                account.closeDeletion()
            },
            secondary: GuideAction("Cancel") { account.closeDeletion() }
        ) {
            GuidePage(verbatim: account.deletionGuideTitle, message: account.deletionGuideMessage) {
                TablyAnimationView(.privacy)
            }
        }
    }
}

#if DEBUG
    public struct DeletionGuidePreview: View {
        @Environment(SessionModel.self) private var session

        public init() {}

        public var body: some View {
            DeletionGuide()
                .environment(AccountModel(session: session, sampleUsername: "tablyreader"))
        }
    }
#endif
