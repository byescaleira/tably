import SwiftUI

#if !os(tvOS)
    public struct WriteMenu: ToolbarContent {
        @Environment(TablyNavigation.self) private var navigation
        @Environment(SessionModel.self) private var session

        public init() {}

        public var body: some ToolbarContent {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("New Post", systemImage: "square.and.pencil", action: newPost)
                    Button("Drafts", systemImage: "tray.full") { navigation.openDrafts() }
                } label: {
                    Label("New Post", systemImage: "square.and.pencil")
                } primaryAction: {
                    newPost()
                }
                .tint(Color.primary)
                .accessibilityAction(named: Text("Drafts")) { navigation.openDrafts() }
            }
        }

        private func newPost() {
            navigation.present(.compose(.newPost), isSignedIn: session.isSignedIn)
        }
    }
#endif
