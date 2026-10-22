import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class ComposeModel {
    public enum Field: Hashable, Sendable {
        case title, source, body
    }

    public enum Submission: Hashable, Sendable {
        case publishing, savingDraft
    }

    public static let previewDelay = Duration.milliseconds(350)
    public static let saveDelay = Duration.milliseconds(600)
    public static let counterThreshold = 18_000

    public let target: ComposeTarget
    public var title = "" {
        didSet {
            guard title != oldValue else { return }
            problem = nil
            guard title.contains(where: \.isNewline) else { return }
            title = title.split(whereSeparator: \.isNewline).joined(separator: " ")
            requestedFocus = .source
        }
    }
    public var sourceURL = "" {
        didSet { if sourceURL != oldValue { problem = nil } }
    }
    public var body = "" {
        didSet { if body != oldValue { problem = nil } }
    }
    public var isConfirmingDiscard = false
    public private(set) var preview: MarkdownDocument?
    public private(set) var submission: Submission?
    public var requestedFocus: Field?
    public private(set) var isSent = false
    public private(set) var problem: TablyError?
    public private(set) var hasSavedDraft = false
    public private(set) var sentDraft: SentDraft?
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let session: SessionModel?
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var isRestored = false

    public init(
        target: ComposeTarget, repositories: Repositories, session: SessionModel? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.target = target
        self.repositories = repositories
        self.session = session
        self.now = now
    }

    public var isPost: Bool {
        if case .reply = target { false } else { true }
    }

    public var isTabNewsDraft: Bool { sentDraft != nil }

    public var isSending: Bool { submission != nil }

    public var isPublishing: Bool { submission == .publishing }

    public var isSavingToTabNews: Bool { submission == .savingDraft }

    public var initialFocus: Field? { hasText ? nil : firstField }

    public var textKey: [String] { [title, sourceURL, body] }

    public func draft(_ status: PublicationDraft.Status = .published) -> PublicationDraft {
        PublicationDraft(
            parentID: target.parentID, title: isPost ? title : "", body: body,
            sourceURL: isPost ? sourceURL : "", status: status)
    }

    public var isBodyTooLong: Bool { draft().problems.contains(.bodyTooLong) }

    public var isTitleTooLong: Bool { draft().problems.contains(.titleTooLong) }

    public var hasInvalidSource: Bool { draft().problems.contains(.invalidSourceURL) }

    public var canSend: Bool { !isSending && draft().isValid }

    public var canSaveToTabNews: Bool { isPost && canSend }

    public var hasText: Bool { !draft().trimmedBody.isEmpty || !draft().trimmedTitle.isEmpty }

    public var firstField: Field { isPost && title.isEmpty ? .title : .body }

    #if DEBUG
        nonisolated public static let longPreviewParent = "preview-long"
    #endif

    public func start() async {
        guard !isRestored else { return }
        isRestored = true
        #if DEBUG
            if target.parentID == Self.longPreviewParent {
                body = String(repeating: "TabNews ", count: PublicationDraft.bodyLimit / 8 + 1)
                await renderPreview()
                return
            }
        #endif
        if case .edit(let reference) = target,
            let sent = await repositories.drafts.sentDrafts().first(where: {
                $0.reference == reference
            })
        {
            sentDraft = sent
            title = sent.title
            sourceURL = sent.sourceURL
            body = sent.body
        }
        if let saved = await repositories.drafts.draft(for: target.draftKey) {
            title = saved.title
            sourceURL = saved.sourceURL
            body = saved.body
            hasSavedDraft = true
        }
        await renderPreview()
    }

    public func textChanged() async {
        try? await Task.sleep(for: Self.previewDelay)
        guard !Task.isCancelled else { return }
        await renderPreview()
        try? await Task.sleep(for: Self.saveDelay)
        guard !Task.isCancelled else { return }
        await saveDraft()
    }

    public func saveDraft() async {
        guard isRestored, !isSent else { return }
        let local = LocalDraft(
            title: isPost ? title : "", body: body, sourceURL: isPost ? sourceURL : "",
            updatedAt: now())
        guard !matchesSentDraft(local) || hasSavedDraft else { return }
        await repositories.drafts.save(local, for: target.draftKey)
        hasSavedDraft = !local.isEmpty
    }

    public func renderPreview() async {
        let text = body
        let parsed = await Task.detached(priority: .userInitiated) {
            MarkdownParser.parse(text)
        }.value
        guard text == body else { return }
        preview = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : parsed
    }

    public func send() async {
        guard canSend else { return }
        await submit(.published)
    }

    public func saveToTabNews() async {
        guard canSaveToTabNews else { return }
        await submit(.draft)
    }

    public func confirmDiscard() {
        isConfirmingDiscard = true
    }

    public func discard() async {
        isConfirmingDiscard = false
        title = sentDraft?.title ?? ""
        sourceURL = sentDraft?.sourceURL ?? ""
        body = sentDraft?.body ?? ""
        hasSavedDraft = false
        await repositories.drafts.remove(target.draftKey)
        await renderPreview()
    }

    private func matchesSentDraft(_ local: LocalDraft) -> Bool {
        guard let sentDraft else { return local.isEmpty }
        return local.title == sentDraft.title && local.body == sentDraft.body
            && local.sourceURL == sentDraft.sourceURL
    }

    private func submit(_ status: PublicationDraft.Status) async {
        submission = status == .draft ? .savingDraft : .publishing
        problem = nil
        defer { submission = nil }
        let draft = draft(status)
        do {
            let saved: Publication
            if case .edit(let reference) = target {
                saved = try await repositories.publications.edit(reference, with: draft)
            } else {
                saved = try await repositories.publications.publish(draft)
            }
            await repositories.drafts.remove(target.draftKey)
            hasSavedDraft = false
            switch status {
            case .draft:
                await repositories.drafts.saveSent(
                    SentDraft(
                        reference: saved.reference, title: draft.trimmedTitle,
                        body: draft.trimmedBody, sourceURL: draft.trimmedSourceURL,
                        savedAt: now()))
            case .published:
                await repositories.drafts.removeSent(saved.reference)
                session?.didPublish(saved)
            }
            isSent = true
        } catch is CancellationError {
        } catch {
            problem = error as? TablyError ?? .onSave
        }
    }
}
