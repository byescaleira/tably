import SwiftUI
import TablyDesignSystem

struct MarkdownCode: View {
    let title: Text?
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            if let title {
                title
                    .font(.chipLabel)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
            }
            ScrollView(.horizontal) {
                Text(verbatim: text)
                    .font(.callout.monospaced())
                    .fixedSize(horizontal: true, vertical: true)
                    .markdownSelectable()
            }
        }
        .padding(.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentSurface(in: .rect(cornerRadius: .radiusM))
    }
}
