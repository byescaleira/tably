import FeatureCore
import SwiftUI
import TablyDesignSystem

struct SessionSheets: ViewModifier {
    @Environment(SessionModel.self) private var session
    @Environment(TablyNavigation.self) private var navigation

    func body(content: Content) -> some View {
        @Bindable var session = session
        @Bindable var navigation = navigation
        content
            .task { await session.observe() }
            .sheet(item: $navigation.sheet) { sheet in
                NavigationStack {
                    RouteScreen(route: sheet.route)
                        .environment(\.close, CloseAction { navigation.dismissSheet() })
                }
                .presentationSizing(.form)
            }
            .onChange(of: navigation.sheet == nil) { _, isClosed in
                guard isClosed else { return }
                navigation.sheetClosed(isSignedIn: session.isSignedIn)
            }
            .onChange(of: session.lastPublished?.id) {
                guard let route = session.publishedRoute else { return }
                navigation.open(route, in: navigation.selectedSection)
            }
            .sheet(isPresented: $session.hasExpired, onDismiss: expiryClosed) {
                SessionExpiredScreen()
            }
            #if os(iOS)
                .task { await session.observeTransfers() }
                .sheet(isPresented: transferShown) { SessionTransferScreen() }
            #endif
    }

    private var transferShown: Binding<Bool> {
        Binding(
            get: { session.isShowingTransfer },
            set: { if !$0 { Task { await session.answerTransfer(approve: false) } } })
    }

    private func expiryClosed() {
        guard session.takeSignInRequest() else { return }
        navigation.selectedSection = .settings
        #if !os(tvOS)
            navigation.present(.signIn)
        #endif
    }
}

private struct SessionExpiredScreen: View {
    @Environment(SessionModel.self) private var session

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Sign In") { session.closeExpiry(signIn: true) },
            secondary: GuideAction("Not Now") { session.closeExpiry(signIn: false) }
        ) {
            GuidePage(verbatim: session.expiredTitle, message: session.expiredMessage) {
                TablyAnimationView(.account)
            }
        }
    }
}

private struct SessionTransferScreen: View {
    @Environment(SessionModel.self) private var session

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Sign In") {
                Task { await session.answerTransfer(approve: true) }
            },
            secondary: GuideAction("Cancel") {
                Task { await session.answerTransfer(approve: false) }
            }
        ) {
            GuidePage(verbatim: session.transferTitle, message: session.transferMessage) {
                TablyAnimationView(.account)
            }
        }
    }
}
