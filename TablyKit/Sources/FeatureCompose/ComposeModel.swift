import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class ComposeModel {
    public static let previewDelay = Duration.milliseconds(350)
    public static let saveDelay = Duration.milliseconds(600)
    public static let counterThreshold = 18_000

    public let target: ComposeTarget
    public var body = "" {
        didSet { if body != oldValue { problem = nil } }
    }
    public var isConfirmingDiscard = false
    public private(set) var preview: MarkdownDocument?
    public private(set) var isSending = false
    public private(set) var isSent = false
    public private(set) var problem: TablyError?
    public private(set) var hasSavedDraft = false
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

    public var draft: PublicationDraft {
        PublicationDraft(parentID: target.parentID, body: body)
    }

    public var isBodyTooLong: Bool { draft.problems.contains(.bodyTooLong) }

    public var canSend: Bool { !isSending && draft.isValid }

    public var hasText: Bool { !draft.trimmedBody.isEmpty }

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
        guard let saved = await repositories.drafts.draft(for: target.draftKey) else { return }
        if body.isEmpty { body = saved.body }
        hasSavedDraft = true
        await renderPreview()
    }

    public func bodyChanged() async {
        try? await Task.sleep(for: Self.previewDelay)
        guard !Task.isCancelled else { return }
        await renderPreview()
        try? await Task.sleep(for: Self.saveDelay)
        guard !Task.isCancelled else { return }
        await saveDraft()
    }

    public func saveDraft() async {
        guard isRestored, !isSent else { return }
        let draft = LocalDraft(body: body, updatedAt: now())
        await repositories.drafts.save(draft, for: target.draftKey)
        hasSavedDraft = !draft.isEmpty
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
        isSending = true
        problem = nil
        defer { isSending = false }
        do {
            let published = try await repositories.publications.publish(draft)
            await repositories.drafts.remove(target.draftKey)
            hasSavedDraft = false
            isSent = true
            session?.didPublish(published)
        } catch is CancellationError {
        } catch {
            problem = error as? TablyError ?? .onSave
        }
    }

    public func confirmDiscard() {
        isConfirmingDiscard = true
    }

    public func discard() async {
        isConfirmingDiscard = false
        body = ""
        preview = nil
        hasSavedDraft = false
        await repositories.drafts.remove(target.draftKey)
    }
}
