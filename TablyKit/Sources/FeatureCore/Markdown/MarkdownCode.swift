import SwiftUI
import TablyDesignSystem

struct MarkdownCode: View {
    let title: Text?
    let text: AttributedString

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            if let title {
                title
                    .font(.chipLabel)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
            }
            MarkdownHorizontalScroll {
                Text(text)
                    .font(MarkdownStyle.codeFont)
                    .markdownSelectable()
            }
        }
        .padding(.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentSurface(in: .rect(cornerRadius: .radiusM))
    }
}

struct MarkdownHorizontalScroll<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        #if os(tvOS)
            content.fixedSize(horizontal: false, vertical: true)
        #else
            ScrollView(.horizontal) {
                content.fixedSize(horizontal: true, vertical: true)
            }
        #endif
    }
}
