import SwiftUI
import TablyDomain

public struct PublicationLink: View {
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    @Environment(LibraryState.self) private var library: LibraryState?
    let publication: Publication
    let summary: PublicationSummary
    var showsAuthorProfile = true
    var removeTitle: String?
    var onRemove: (() -> Void)?

    public init(
        publication: Publication, summary: PublicationSummary, showsAuthorProfile: Bool = true,
        removeTitle: String? = nil, onRemove: (() -> Void)? = nil
    ) {
        self.publication = publication
        self.summary = summary
        self.showsAuthorProfile = showsAuthorProfile
        self.removeTitle = removeTitle
        self.onRemove = onRemove
    }

    private var canLike: Bool { library != nil && !publication.isComment }

    private var isLiked: Bool { library?.isLiked(publication.reference) ?? false }

    public var body: some View {
        Button {
            open(.publication(publication.reference), in: section)
        } label: {
            PublicationRow(summary: summary)
        }
        .buttonStyle(.plain)
        .contextMenu {
            if canLike {
                Button(summary.likeTitle(isLiked), systemImage: isLiked ? "heart.slash" : "heart") {
                    toggleLike()
                }
            }
            if showsAuthorProfile {
                Button(summary.authorProfileTitle, systemImage: "person", action: openProfile)
            }
            if let removeTitle, let onRemove {
                Divider()
                Button(
                    removeTitle, systemImage: "minus.circle", role: .destructive, action: onRemove)
            }
        }
        .accessibilityActions {
            if canLike {
                Button(summary.likeTitle(isLiked), action: toggleLike)
            }
            if showsAuthorProfile {
                Button(summary.authorProfileTitle, action: openProfile)
            }
            if let removeTitle, let onRemove {
                Button(removeTitle, action: onRemove)
            }
        }
    }

    private func toggleLike() {
        Task { await library?.toggleLike(publication) }
    }

    private func openProfile() {
        open(.person(username: publication.reference.username), in: section)
    }
}
