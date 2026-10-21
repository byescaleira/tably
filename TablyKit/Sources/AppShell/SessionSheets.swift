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
            .sheet(isPresented: $session.hasExpired, onDismiss: expiryClosed) {
                SessionExpiredScreen()
            }
    }

    private func expiryClosed() {
        guard session.takeSignInRequest() else { return }
        navigation.selectedSection = .account
        navigation.present(.signIn)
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
