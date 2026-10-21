import FeatureCore
import SwiftUI
import TablyDesignSystem

struct MarkdownPreviewRow: View {
    var body: some View {
        #if DEBUG
            Section {
                SettingsRow(
                    "Markdown Preview", symbol: "doc.richtext", color: RetroColor.teal.color
                ) {
                    MarkdownPreviewScreen()
                }
            } footer: {
                Text("Every construct of the TabNews markdown, drawn by the app's reader.")
            }
        #endif
    }
}
