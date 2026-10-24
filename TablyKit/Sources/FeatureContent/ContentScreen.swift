import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain
import TipKit

public struct ContentScreen: View {
    @Environment(ContentModel.self) private var content
    @State private var headerHeight: CGFloat = 0
    @State private var scrolledPastHeader = false
    @State private var reading = ReadingLayout()
    @State private var position = ScrollPosition(edge: .top)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    public init() {}

    private var navigationTitle: String {
        #if os(iOS)
            scrolledPastHeader ? content.displayedTitle : ""
        #elseif os(tvOS)
            ""
        #else
            content.displayedTitle
        #endif
    }

    public var body: some View {
        Group {
            if content.showsEmptyState {
                ContentEmptyState()
            } else if content.safetyNotice != nil {
                ContentSafetyNotice()
            } else {
                #if os(tvOS)
                    if voiceOverEnabled {
                        scrollingContent
                    } else {
                        ContentPages()
                    }
                #else
                    scrollingContent
                #endif
            }
        }
        .confetti(trigger: content.celebrations, from: content.celebratedID)
        .sensoryFeedback(.impact(weight: .light), trigger: content.celebrations)
        .background(.groupedBackground)
        .fontDesign(.rounded)
        .toolbar { ContentToolbar() }
        .task { await content.start() }
        .modifier(ListenPreparation())
        .contentTranslation()
        .modifier(ContentParticipation())
        .navigationTitle(navigationTitle)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

extension ContentScreen {
    @ViewBuilder fileprivate var scrollingContent: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: .spaceXL) {
                    ContentHeader()
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.height
                        } action: {
                            headerHeight = $0
                        }
                    ContentDiscussionLink()
                    ContentBody()
                        .onGeometryChange(for: CGRect.self) {
                            $0.frame(in: .scrollView)
                        } action: {
                            reading.bodyTop = Double($0.minY)
                            reading.bodyHeight =
                                content.isReadyForReading ? Double($0.height) : 0
                        }
                    ContentComments()
                }
                .padding(.horizontal, .spaceInset)
                .padding(.vertical, .spaceL)
            }
            .readableWidth()
            .scrollPosition($position)
            .onScrollGeometryChange(for: CGFloat.self) {
                $0.contentOffset.y + $0.contentInsets.top
            } action: { _, offset in
                scrolledPastHeader = headerHeight > 0 && offset > headerHeight
                reading.offset = Double(offset)
            }
            .onScrollGeometryChange(for: CGFloat.self) {
                $0.containerSize.height
            } action: { _, height in
                reading.visibleHeight = Double(height)
            }
            .onChange(of: reading.progress) { _, progress in
                Task { await content.readingProgressChanged(progress) }
            }
            .onChange(
                of: RestoreKey(
                    isMeasured: reading.isMeasured,
                    isPending: content.restoredProgress != nil),
                initial: true
            ) {
                guard reading.isMeasured, let progress = content.takeRestoredProgress()
                else { return }
                position.scrollTo(y: CGFloat(reading.restoreOffset(for: progress)))
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .background else { return }
                Task { await content.readingProgressChanged(reading.progress, force: true) }
            }
            .onDisappear {
                Task { await content.readingProgressChanged(reading.progress, force: true) }
            }
            .onChange(of: content.commentsScrollRequest) {
                withAnimation(reduceMotion ? nil : .smooth) {
                    proxy.scrollTo(ContentModel.commentsAnchor, anchor: .top)
                }
            }
            .onChange(of: content.focusedCommentID) { _, id in
                guard let id else { return }
                withAnimation(reduceMotion ? nil : .smooth) {
                    proxy.scrollTo(id, anchor: .top)
                }
            }
        }
    }
}

private struct LikeTipAnchor: ViewModifier {
    let isLiked: Bool

    func body(content: Content) -> some View {
        #if os(tvOS)
            content
        #else
            content
                .popoverTip(LikeTip())
                .onChange(of: isLiked) { _, isLiked in
                    if isLiked { LikeTip().invalidate(reason: .actionPerformed) }
                }
        #endif
    }
}

private struct RestoreKey: Equatable {
    let isMeasured: Bool
    let isPending: Bool
}

private struct ContentToolbar: ToolbarContent {
    @Environment(ContentModel.self) private var content
    @Environment(SavedLibrary.self) private var saved: SavedLibrary?
    @Environment(\.pro) private var pro

    var body: some ToolbarContent {
        ContentListenItem()
        #if !os(tvOS)
            if content.canLike, let saved, let publication = content.publication {
                let isSaved = saved.isSaved(publication.reference)
                ToolbarItem(placement: .primaryAction) {
                    Button(content.saveTitle(isSaved: isSaved), systemImage: "bookmark") {
                        if isSaved {
                            Task { await saved.remove(publication.reference) }
                        } else {
                            pro.perform { Task { await saved.save(publication) } }
                        }
                    }
                    .symbolEffect(.bounce, value: isSaved)
                    .sensoryFeedback(.impact(weight: .light), trigger: isSaved)
                    .tint(isSaved ? Color.retroMustard : Color.primary)
                    .accessibilityValue(isSaved ? content.savedValue : pro.requirement)
                    .accessibilityIdentifier("content.save")
                }
            }
        #endif
        if content.canLike {
            ToolbarItem(placement: .primaryAction) {
                Button(content.likeTitle, systemImage: "heart") {
                    Task { await content.toggleLike() }
                }
                .modifier(LikeTipAnchor(isLiked: content.isLiked))
                .symbolEffect(.bounce, value: content.isLiked)
                .sensoryFeedback(.impact(weight: .light), trigger: content.isLiked)
                .tint(content.isLiked ? Color.negative : Color.primary)
                .accessibilityValue(content.isLiked ? Text("In Your Library") : Text(verbatim: ""))
            }
            FixedToolbarSpacer(placement: .primaryAction)
        }
        #if !os(tvOS)
            if let id = content.ownPostID {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button(content.editTitle, systemImage: "pencil") { content.edit(id) }
                        Divider()
                        Button(content.deleteTitle, systemImage: "trash", role: .destructive) {
                            content.confirmDeletion(of: id)
                        }
                    } label: {
                        Label(content.moreTitle, systemImage: "ellipsis")
                    }
                    .tint(Color.primary)
                }
            } else if content.canModeratePost, let author = content.publication?.reference.username
            {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        if content.canHidePost {
                            Button(content.hidePostTitle, systemImage: "eye.slash") {
                                Task { await content.hidePost() }
                            }
                        }
                        if content.canBlock(author) {
                            Button(
                                content.blockTitle(author), systemImage: "hand.raised",
                                role: .destructive
                            ) {
                                content.block(author)
                            }
                        }
                    } label: {
                        Label(content.moreTitle, systemImage: "ellipsis")
                    }
                    .tint(Color.primary)
                }
            }
            if let url = content.shareURL {
                FixedToolbarSpacer(placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: url, subject: Text(content.title)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .tint(Color.primary)
                }
            }
        #endif
    }
}

private struct ContentBody: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        if let document = content.displayedDocument, content.hasBody {
            Divider()
            MarkdownView(document)
        } else if content.isLoading {
            Divider()
            VStack(alignment: .leading, spacing: .spaceS) {
                ForEach(ContentModel.placeholderLines, id: \.self) { line in
                    Text(line)
                }
            }
            .loading(true)
            .accessibilityHidden(true)
        }
    }
}

private struct ContentEmptyState: View {
    @Environment(ContentModel.self) private var content
    @Environment(\.close) private var close

    var body: some View {
        Group {
            if let failure = content.failure, !content.isUnavailable,
                let actionTitle = content.emptyStateActionTitle
            {
                FailureStateView(
                    failure, title: content.emptyStateTitle,
                    message: content.emptyStateDescription, actionTitle: actionTitle,
                    action: perform)
            } else {
                EmptyStateView(
                    title: content.emptyStateTitle, description: content.emptyStateDescription,
                    actionTitle: content.emptyStateActionTitle, action: perform
                ) {
                    VStack(alignment: .leading, spacing: .space2XS) {
                        Text(content.exampleTitle).font(.rowTitle)
                        Text(content.exampleDetails).font(.rowDetail).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func perform() {
        switch content.emptyStateAction {
        case .retry: Task { await content.start() }
        case .back: close()
        case nil: break
        }
    }
}

private struct ContentParticipation: ViewModifier {
    @Environment(ContentModel.self) private var content
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.close) private var close

    func body(content view: Content) -> some View {
        @Bindable var content = content
        return
            view
            .onChange(of: content.accountRequest) { navigation.present(.signIn) }
            .onChange(of: content.composeRequest) {
                guard let target = content.takeComposeRequest() else { return }
                navigation.present(.compose(target), isSignedIn: content.isSignedIn)
            }
            .onChange(of: content.lastPublishedID) { Task { await content.insertPublished() } }
            .onChange(of: content.lastEdited) { content.applyEdited() }
            .onChange(of: content.isPostDeleted) {
                if content.isPostDeleted { close() }
            }
            .sheet(isPresented: $content.isConfirmingDeletion) {
                DeleteContentGuide().environment(content)
            }
            .onChange(of: navigation.sheet == nil) { _, isClosed in
                guard isClosed, !content.isSignedIn else { return }
                content.cancelPendingAction()
            }
            .task(id: content.isSignedIn) { await content.resumePendingAction() }
            #if DEBUG
                .task(id: content.commentsPhase) {
                    guard UserDefaults.standard.bool(forKey: "tably.developer.sampleVoteError")
                    else { return }
                    content.previewVoteErrors()
                }
                .task(id: content.votablePostID) {
                    guard UserDefaults.standard.bool(forKey: "tably.developer.sampleCelebration")
                    else { return }
                    try? await Task.sleep(for: .seconds(2))
                    content.previewCelebration()
                }
            #endif
    }
}

private struct DeleteContentGuide: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        GuideSheet(
            index: 0, count: 1, isWorking: content.isDeleting,
            primary: GuideAction("Delete") { Task { await content.deletePending() } },
            secondary: GuideAction("Keep") { content.cancelDeletion() }
        ) {
            GuidePage(verbatim: content.deleteGuideTitle, message: content.deleteGuideMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}

private struct ContentSafetyNotice: View {
    @Environment(ContentModel.self) private var content

    var body: some View {
        AnimatedEmptyStateView(
            .privacy, title: content.safetyNoticeTitle, description: content.safetyNoticeMessage
        ) {
            Button(content.safetyNoticeAction) { Task { await content.liftSafetyNotice() } }
                .primaryButton()
        }
    }
}
