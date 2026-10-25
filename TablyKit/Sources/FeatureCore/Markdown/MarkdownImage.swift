import SwiftUI
import TablyDesignSystem
import TablyDomain

struct MarkdownImage: View {
    @Environment(\.savedImageFiles) private var savedImageFiles
    let source: String
    let alt: String

    var body: some View {
        if let url = savedImageFiles[SavedImages.name(of: source)] ?? MarkdownText.imageURL(source)
        {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit().clipShape(.rect(cornerRadius: .radiusM))
                case .failure:
                    altLabel
                default:
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(alt.isEmpty ? Text("Image") : Text(verbatim: alt))
            .accessibilityAddTraits(.isImage)
        } else {
            altLabel
        }
    }

    private var altLabel: some View {
        Label {
            alt.isEmpty ? Text("Image") : Text(verbatim: alt)
        } icon: {
            Image(systemName: "photo")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}
