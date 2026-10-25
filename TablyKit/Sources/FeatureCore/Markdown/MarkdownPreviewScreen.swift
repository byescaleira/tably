import SwiftUI
import TablyDesignSystem
import TablyMarkdown

#if DEBUG
    public struct MarkdownPreviewScreen: View {
        public init() {}

        public var body: some View {
            ScrollView {
                MarkdownView(MarkdownSample.document)
                    .padding(.horizontal, .spaceInset)
                    .padding(.vertical, .spaceL)
            }
            .readableWidth()
            .background(.groupedBackground)
            .fontDesign(.rounded)
            .navigationTitle("Markdown Preview")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
#endif
