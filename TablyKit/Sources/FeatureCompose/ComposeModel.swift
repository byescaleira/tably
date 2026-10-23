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
    public private(set) var original: Publication?
    public private(set) var isLoadingOriginal = false
    public private(set) var loadFailure: TablyError?
    public var isShowingSavedGuide = false
    public private(set) var wantsDrafts = false
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let session: SessionModel?
    @ObservationIgnored let now: @Sendable () -> Date
    @ObservationIgnored private var isRestored = false
    @ObservationIgnored private var isFinished = false
    @ObservationIgnored private var ownerID: String?

    public init(
        target: ComposeTarget, repositories: Repositories, session: SessionModel? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.target = target
        self.repositories = repositories
        self.session = session
        self.now = now
    }

    public var localKey: String {
        "\(ownerID ?? session?.account?.person.id ?? "")/\(target.draftKey)"
    }

    #if DEBUG
        nonisolated public static let longPreviewParent = "preview-long"
        nonisolated public static let editPreview = PublicationReference(
            username: "welovetech", slug: "sera-que-esse-sera-o-futuro-do-dev")
        nonisolated public static let savedGuidePreview = PublicationReference(
            username: "tably", slug: "preview-saved")
        nonisolated public static let missingPreview = PublicationReference(
            username: "tably", slug: "tably-post-that-does-not-exist")
    #endif

    public func start() async {
        guard !isRestored else { return }
        isRestored = true
        if let session, session.isLoadingAccount { await session.loadAccount() }
        ownerID = session?.account?.person.id ?? (session?.isSignedIn == true ? "?" : "")
        #if DEBUG
            if target == .edit(Self.savedGuidePreview) {
                isShowingSavedGuide = true
                return
            }
            if target.parentID == Self.longPreviewParent {
                body = String(repeating: "TabNews ", count: PublicationDraft.bodyLimit / 8 + 1)
                await renderPreview()
                return
            }
        #endif
        if case .edit(let reference, _) = target,
            let sent = await repositories.drafts.sentDrafts().first(where: {
                $0.reference == reference
            })
        {
            sentDraft = sent
            title = sent.title
            sourceURL = sent.sourceURL
            body = sent.body
        } else if case .edit(let reference, _) = target {
            await loadOriginal(reference)
        }
        await restoreLocalDraft()
        await renderPreview()
    }

    private func restoreLocalDraft() async {
        guard let saved = await repositories.drafts.draft(for: localKey) else { return }
        title = saved.title
        sourceURL = saved.sourceURL
        body = saved.body
        hasSavedDraft = true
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
        guard isRestored, !isSent, !isFinished, submission == nil else { return }
        let local = LocalDraft(
            title: isPost ? title : "", body: body, sourceURL: isPost ? sourceURL : "",
            updatedAt: now(), key: localKey, target: target)
        guard !matchesStoredCopy(local) else {
            guard hasSavedDraft else { return }
            hasSavedDraft = false
            await repositories.drafts.remove(localKey)
            return
        }
        await repositories.drafts.save(local, for: localKey)
        hasSavedDraft = true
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
        title = original?.title ?? sentDraft?.title ?? ""
        sourceURL = original?.sourceURL?.absoluteString ?? sentDraft?.sourceURL ?? ""
        body = original?.body ?? sentDraft?.body ?? ""
        hasSavedDraft = false
        await repositories.drafts.remove(localKey)
        await renderPreview()
    }

    public func chooseAfterSaving(showingDrafts: Bool) {
        wantsDrafts = showingDrafts
        isShowingSavedGuide = false
    }

    public func savedGuideDismissed() {
        isSent = true
    }

    public func retryOriginal() async {
        guard case .edit(let reference, _) = target else { return }
        loadFailure = nil
        await loadOriginal(reference)
        await restoreLocalDraft()
        await renderPreview()
    }

    private func loadOriginal(_ reference: PublicationReference) async {
        isLoadingOriginal = true
        defer { isLoadingOriginal = false }
        do {
            let loaded = try await repositories.publications.publication(reference)
            original = loaded
            title = loaded.title ?? ""
            sourceURL = loaded.sourceURL?.absoluteString ?? ""
            body = loaded.body ?? ""
        } catch is CancellationError {
        } catch {
            loadFailure = error as? TablyError ?? .onFetch
        }
    }

    private func matchesStoredCopy(_ local: LocalDraft) -> Bool {
        if let original {
            return local.title == (isPost ? original.title ?? "" : "")
                && local.body == original.body ?? ""
                && local.sourceURL == (isPost ? original.sourceURL?.absoluteString ?? "" : "")
        }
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
            if case .edit(let reference, _) = target {
                saved = try await repositories.publications.edit(reference, with: draft)
            } else {
                saved = try await repositories.publications.publish(draft)
            }
            isFinished = true
            await repositories.drafts.remove(localKey)
            hasSavedDraft = false
            switch status {
            case .draft:
                await repositories.drafts.saveSent(
                    SentDraft(
                        reference: saved.reference, title: draft.trimmedTitle,
                        body: draft.trimmedBody, sourceURL: draft.trimmedSourceURL,
                        savedAt: now()))
                guard target == .newPost else {
                    isSent = true
                    return
                }
                isShowingSavedGuide = true
                return
            case .published:
                await repositories.drafts.removeSent(saved.reference)
                if original != nil {
                    session?.didEdit(saved)
                } else {
                    session?.didPublish(saved)
                }
            }
            isSent = true
        } catch is CancellationError {
        } catch {
            submission = nil
            problem = error as? TablyError ?? .onSave
            await saveDraft()
        }
    }
}
