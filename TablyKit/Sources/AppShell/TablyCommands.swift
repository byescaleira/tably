#if !os(tvOS)
    import FeatureCore
    import SwiftUI

    public struct TablyCommands: Commands {
        @FocusedValue(\.tablyNavigation) private var navigation
        @FocusedValue(\.tablySession) private var session
        @Environment(\.openWindow) private var openWindow

        public init() {}

        public var body: some Commands {
            CommandGroup(replacing: .newItem) {
                Button("New Post") {
                    navigation?.present(.compose(.newPost), isSignedIn: session?.isSignedIn == true)
                }
                .keyboardShortcut("n")
                .disabled(navigation == nil)
                #if !os(visionOS)
                    Button("New Window") { openWindow(id: TablyScene.main) }
                        .keyboardShortcut("n", modifiers: [.command, .shift])
                #endif
            }
            CommandGroup(before: .toolbar) {
                Button("Refresh") { navigation?.refreshSelected() }
                    .keyboardShortcut("r")
                    .disabled(navigation?.canRefresh != true)
                Divider()
                ForEach(Array(AppSection.tabs.enumerated()), id: \.element) { index, section in
                    Button(section.title) { navigation?.selectTab(at: index) }
                        .keyboardShortcut(KeyEquivalent(Character(String(index + 1))))
                        .disabled(navigation == nil)
                }
                Divider()
            }
        }
    }
#endif

public enum TablyScene {
    public static let main = "main"
}
