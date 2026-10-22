import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

#if os(tvOS)
    import DeviceDiscoveryUI
    import Network
#endif

public struct AccountScreen<Profile: View>: View {
    @Environment(AccountModel.self) private var account
    private let profile: (String?) -> Profile

    public init(@ViewBuilder profile: @escaping (String?) -> Profile) {
        self.profile = profile
    }

    public var body: some View {
        @Bindable var account = account
        Group {
            switch account.phase {
            case .signedOut:
                #if os(tvOS)
                    TVAccountInvitation()
                        .navigationTitle(account.title)
                #else
                    AccountInvitation()
                        .navigationTitle(account.title)
                #endif
            case .loading:
                profile(nil)
                    .disabled(true)
                    .navigationTitle(account.title)
            case .failed:
                AccountFailure()
                    .navigationTitle(account.title)
            case .signedIn(let username):
                profile(username)
                    .id(account.profileKey)
                    .toolbar { AccountMenu() }
            }
        }
        .background(.groupedBackground)
        .fontDesign(.rounded)
        .sheet(isPresented: $account.isConfirmingSignOut) { SignOutGuide() }
        .sheet(isPresented: $account.isConfirmingDeletion) { DeletionGuide() }
    }
}

private struct AccountInvitation: View {
    @Environment(AccountModel.self) private var account
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        AnimatedEmptyStateView(
            .account, title: account.invitationTitle, description: account.invitationMessage
        ) {
            VStack(spacing: .spaceS) {
                Button(account.signInTitle) { navigation.present(.signIn) }
                    .primaryButton()
                Button(account.signUpTitle) { navigation.present(.signUp) }
                    .buttonStyle(.borderless)
                    .font(.buttonLabel)
            }
        }
    }
}

#if os(tvOS)
    private struct TVAccountInvitation: View {
        @Environment(AccountModel.self) private var account
        @Environment(\.devicePickerSupports) private var devicePickerSupports

        var body: some View {
            @Bindable var account = account
            AnimatedEmptyStateView(
                .account, title: account.invitationTitle, description: account.invitationMessage
            ) {
                VStack(spacing: .spaceM) {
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
            }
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
    @Environment(\.appTint) private var appTint

    var body: some View {
        EmptyStateView(
            title: account.failureTitle, description: account.failureMessage,
            actionTitle: account.retryTitle, action: { Task { await account.retry() } }
        ) {
            VStack(spacing: .spaceS) {
                Chip(account.exampleChip, color: appTint, shape: .capsule)
                Text(account.exampleTabcoins).font(.amountTitle)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }
}

private struct AccountMenu: ToolbarContent {
    @Environment(AccountModel.self) private var account
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.open) private var open

    var body: some ToolbarContent {
        #if os(tvOS)
            ToolbarItem(placement: .primaryAction) {
                Button(account.signOutTitle, systemImage: "rectangle.portrait.and.arrow.right") {
                    account.confirmSignOut()
                }
            }
        #else
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button(account.newPostTitle, systemImage: "square.and.pencil") {
                        navigation.present(.compose(.newPost))
                    }
                    Button(account.draftsTitle, systemImage: "tray") {
                        open(.tabNewsDrafts, in: .account)
                    }
                    Divider()
                    Button(account.signOutTitle, systemImage: "rectangle.portrait.and.arrow.right")
                    {
                        account.confirmSignOut()
                    }
                    Button(account.deleteTitle, systemImage: "trash", role: .destructive) {
                        account.confirmDeletion()
                    }
                } label: {
                    Label(account.menuTitle, systemImage: "ellipsis")
                }
                .tint(Color.primary)
            }
            FixedToolbarSpacer(placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) {
                Button(account.editTitle, systemImage: "pencil") {
                    open(.editProfile, in: .account)
                }
                .tint(Color.primary)
            }
        #endif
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
