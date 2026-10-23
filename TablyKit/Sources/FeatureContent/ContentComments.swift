import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct ContentComments: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if content.phase == .loaded, !content.isUnavailable {
            Divider()
            VStack(alignment: .leading, spacing: .space2XS) {
                Text(content.commentsTitle)
                    .sectionTitle()
                    .accessibilityAddTraits(.isHeader)
                if let footer = content.commentsFooter {
                    Text(footer).font(.rowDetail).foregroundStyle(.secondary)
                }
            }
            .id(ContentModel.commentsAnchor)
            if let id = content.postReplyID {
                ReplyButton(id: id)
            }
            if content.isLoadingComments {
                CommentPlaceholders()
            } else if content.commentsFailure != nil {
                CommentsFailure()
            } else if content.hasNoComments {
                EmptySectionView(content.emptyCommentsText, animation: .conversation)
            } else {
                ForEach(
                    content.commentRows(
                        maximumIndent: ContentModel.maximumIndent(
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize))
                ) { row in
                    CommentRowView(row: row)
                }
            }
        }
    }
}

private struct CommentPlaceholders: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        let placeholder = content.placeholderComment
        VStack(alignment: .leading, spacing: .spaceXL) {
            ForEach(0..<ContentModel.placeholderComments, id: \.self) { _ in
                VStack(alignment: .leading, spacing: .spaceS) {
                    HStack(spacing: .spaceS) {
                        Text(placeholder.author).font(.rowTitle)
                        Text(placeholder.details).font(.rowDetail)
                    }
                    Text(placeholder.body)
                }
            }
        }
        .loading(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading comments"))
    }
}

private struct CommentsFailure: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            Text(content.commentsFailureDescription).font(.rowDetail).foregroundStyle(.secondary)
            RetryButton { await content.loadComments() }
        }
    }
}

private struct CommentRowView: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    let row: CommentRow

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceS) {
            AdaptiveRow(spacing: .spaceL) {
                Button {
                    withAnimation(reduceMotion ? nil : .snappy) { content.toggle(row.id) }
                } label: {
                    CommentHeader(row: row)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(row.accessibilityLabel)
                .accessibilityValue(row.isCollapsed ? Text("Collapsed") : Text("Expanded"))
                .contextMenu {
                    if let author = row.author, let title = row.profileTitle {
                        Button(title, systemImage: "person") {
                            open(.person(username: author), in: section)
                        }
                    }
                    CommentTranslationAction(row: row)
                    CommentReplyAction(row: row)
                    OwnCommentActions(row: row)
                }
                .accessibilityActions {
                    if let author = row.author, let title = row.profileTitle {
                        Button(title) { open(.person(username: author), in: section) }
                    }
                    CommentTranslationAction(row: row)
                    CommentReplyAction(row: row)
                    CommentVoteActions(row: row)
                    OwnCommentActions(row: row)
                }
                if content.showsVotes(on: row) {
                    VoteControl(id: row.id, isCompact: true)
                }
            }
            VoteError(id: row.id)
            if !row.isCollapsed {
                CommentBody(row: row)
                TranslationControl(target: .comment(row.id), showsTranslateButton: false)
            }
        }
        .id(row.id)
        .padding(.leading, CGFloat(row.depth) * (.spaceHairline + .spaceM))
        .background(alignment: .leading) {
            HStack(spacing: .spaceM) {
                ForEach(0..<row.depth, id: \.self) { _ in
                    Capsule().fill(.quaternary).frame(width: .spaceHairline)
                }
            }
        }
    }
}

private struct CommentHeader: View {
    let row: CommentRow

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: .spaceS) {
            CommentHeaderText(row: row)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .rotationEffect(.degrees(row.isCollapsed ? 0 : 90))
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: .rowHeight, alignment: .leading)
        .contentShape(.rect)
    }
}

private struct CommentHeaderText: View {
    let row: CommentRow

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            AdaptiveStack(spacing: .spaceS) {
                Text(row.authorText)
                    .font(.rowTitle)
                    .foregroundStyle(row.authorStyle)
                if let details = row.details {
                    Text(details).font(.rowDetail).foregroundStyle(.secondary)
                }
            }
            if let replying = row.replyingText {
                Text(replying).font(.rowDetail).foregroundStyle(.secondary)
            }
            if let hidden = row.hiddenText {
                Text(hidden).font(.rowDetail).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CommentBody: View {
    @Environment(ContentModel.self) private var content
    let row: CommentRow

    var body: some View {
        if let document = content.displayedDocument(of: row), !document.blocks.isEmpty {
            MarkdownView(document)
        }
    }
}

struct ContentDiscussionLink: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section

    var body: some View {
        if content.isComment {
            VStack(alignment: .leading, spacing: .space2XS) {
                Button {
                    Task {
                        if let root = await content.discussionRoot() {
                            open(.publication(root), in: section)
                        }
                    }
                } label: {
                    HStack(spacing: .spaceS) {
                        if content.isOpeningDiscussion {
                            ProgressView()
                        } else {
                            Image(systemName: "bubble.left.and.bubble.right")
                        }
                        Text("See the Whole Discussion")
                    }
                    .frame(minHeight: .rowHeight)
                    .contentShape(.rect)
                }
                .disabled(content.isOpeningDiscussion)
                if let error = content.discussionErrorText {
                    Text(error).font(.rowDetail).foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct CommentTranslationAction: View {
    @Environment(ContentModel.self) private var content
    let row: CommentRow

    var body: some View {
        let target = TranslationTarget.comment(row.id)
        if content.canTranslate(target) {
            switch content.translationState(of: target) {
            case .original, .failed:
                Button(content.translateTitle, systemImage: "translate") {
                    content.translate(target)
                }
            case .translated:
                Button(content.seeOriginalTitle, systemImage: "text.bubble") {
                    content.showOriginal(target)
                }
            case .translating:
                EmptyView()
            }
        }
    }
}

private struct CommentVoteActions: View {
    @Environment(ContentModel.self) private var content
    let row: CommentRow

    var body: some View {
        if content.showsVotes(on: row), content.canVote(on: row.id) {
            ForEach(VoteDirection.allCases, id: \.self) { direction in
                Button(direction.title) { Task { await content.vote(on: row.id, direction) } }
            }
        }
    }
}

private struct ReplyButton: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.appTint) private var appTint
    let id: String

    var body: some View {
        Button {
            content.reply(to: id)
        } label: {
            TextActionLabel(text: content.commentTitle, systemImage: "bubble.left")
        }
        .buttonStyle(.plain)
        .foregroundStyle(appTint)
    }
}

private struct CommentReplyAction: View {
    @Environment(ContentModel.self) private var content
    let row: CommentRow

    var body: some View {
        if content.canReply(to: row.id) {
            Button(content.replyTitle, systemImage: "arrowshape.turn.up.left") {
                content.reply(to: row.id)
            }
        }
    }
}

private struct OwnCommentActions: View {
    @Environment(ContentModel.self) private var content
    let row: CommentRow

    var body: some View {
        if content.isOwn(row.id) {
            Divider()
            Button(content.editTitle, systemImage: "pencil") { content.edit(row.id) }
            Divider()
            Button(content.deleteTitle, systemImage: "trash", role: .destructive) {
                content.confirmDeletion(of: row.id)
            }
        }
    }
}
