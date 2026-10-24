import SwiftUI
import TablyDomain

public struct PublicationLink: View {
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    @Environment(\.readingRoute) private var readingRoute
    @Environment(\.appTint) private var appTint
    @Environment(LibraryState.self) private var library: LibraryState?
    @Environment(SessionModel.self) private var session: SessionModel?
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

    private var isReading: Bool { readingRoute == .publication(publication.reference) }

    private var isLiked: Bool { library?.isLiked(publication.reference) ?? false }

    private var canModerate: Bool {
        #if os(tvOS)
            false
        #else
            library != nil && !publication.isComment
                && publication.reference.username.lowercased()
                    != session?.account?.person.username.lowercased()
        #endif
    }

    public var body: some View {
        Button {
            open(.publication(publication.reference), in: section)
        } label: {
            PublicationRow(summary: summary)
        }
        .buttonStyle(.plain)
        .modifier(SelectedRow(isOn: isReading, tint: appTint))
        .accessibilityAddTraits(isReading ? .isSelected : [])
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
            if canModerate {
                Divider()
                Button(summary.hideTitle, systemImage: "eye.slash", action: hide)
                Button(
                    summary.blockTitle, systemImage: "hand.raised", role: .destructive,
                    action: block)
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
            if canModerate {
                Button(summary.hideTitle, action: hide)
                Button(summary.blockTitle, action: block)
            }
        }
    }

    private func hide() {
        Task { await library?.hide(publication) }
    }

    private func block() {
        library?.askToBlock(publication.reference.username)
    }

    private func toggleLike() {
        Task { await library?.toggleLike(publication) }
    }

    private func openProfile() {
        open(.person(username: publication.reference.username), in: section)
    }
}

private struct SelectedRow: ViewModifier {
    let isOn: Bool
    let tint: Color

    func body(content: Content) -> some View {
        if isOn {
            content.listRowBackground(SelectedRowBackground(tint: tint))
        } else {
            content
        }
    }
}

private struct SelectedRowBackground: View {
    let tint: Color

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(tint).frame(width: .spaceXS)
            tint.opacity(.opacitySoft)
        }
    }
}
