import SwiftUI
import TablyDomain

public struct PublicationLink: View {
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    let publication: Publication
    let summary: PublicationSummary
    var showsAuthorProfile = true

    public init(
        publication: Publication, summary: PublicationSummary, showsAuthorProfile: Bool = true
    ) {
        self.publication = publication
        self.summary = summary
        self.showsAuthorProfile = showsAuthorProfile
    }

    public var body: some View {
        Button {
            open(.publication(publication.reference), in: section)
        } label: {
            PublicationRow(summary: summary)
        }
        .buttonStyle(.plain)
        .contextMenu {
            if showsAuthorProfile {
                Button(summary.authorProfileTitle, systemImage: "person", action: openProfile)
            }
        }
        .accessibilityActions {
            if showsAuthorProfile {
                Button(summary.authorProfileTitle, action: openProfile)
            }
        }
    }

    private func openProfile() {
        open(.person(username: publication.reference.username), in: section)
    }
}
