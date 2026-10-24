import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class ContentModel {
    public enum Phase: Equatable, Sendable {
        case loading, loaded
        case failed(TablyError)
    }

    public static let editedThreshold: TimeInterval = 60

    public let reference: PublicationReference
    public internal(set) var publication: Publication?
    public internal(set) var document: MarkdownDocument?
    public private(set) var phase = Phase.loading
    public internal(set) var comments: [CommentNode] = []
    public internal(set) var commentsPhase = Phase.loading
    public internal(set) var collapsed: Set<String> = []
    public private(set) var isOpeningDiscussion = false
    public private(set) var discussionError: TablyError?
    var commentDocuments: [String: MarkdownDocument] = [:]
    var commentPublications: [String: Publication] = [:]
    public internal(set) var votes: [String: VoteState] = [:]
    public internal(set) var accountRequest = 0
    @ObservationIgnored var pendingAction: PendingAction?
    public internal(set) var composeRequest: ComposeTarget?
    public internal(set) var focusedCommentID: String?
    public internal(set) var commentsScrollRequest = 0
    public internal(set) var celebrations = 0
    public internal(set) var celebratedID: String?
    public internal(set) var pendingDeletionID: String?
    public internal(set) var isDeleting = false
    public internal(set) var deletionError: TablyError?
    public internal(set) var isPostDeleted = false
    @ObservationIgnored let session: SessionModel?
    @ObservationIgnored let library: LibraryState?
    @ObservationIgnored let terms: ParticipationTerms?
    @ObservationIgnored var isOpenRecorded = false
    public internal(set) var restoredProgress: Double?
    public internal(set) var summaryState = SummaryState.idle
    @ObservationIgnored let summarizer: (any PostSummarizer)?
    @ObservationIgnored let previewOwner: String?
    public internal(set) var translationStates: [TranslationTarget: TranslationState] = [:]
    public internal(set) var translationRequest = 0
    var translatedTitle: String?
    var translatedDocument: MarkdownDocument?
    var translatedComments: [String: MarkdownDocument] = [:]
    var languages: [TranslationTarget: Locale.Language] = [:]
    var translationQueue: [TranslationTarget] = []
    @ObservationIgnored var isTranslatingQueue = false
    @ObservationIgnored let supportsTranslation: Bool
    @ObservationIgnored let isTranslationOn: @MainActor () -> Bool
    @ObservationIgnored let appLanguage: @Sendable () -> Locale.Language
    @ObservationIgnored let repositories: Repositories
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var request = 0
    @ObservationIgnored var commentsRequest = 0

    public init(
        reference: PublicationReference, repositories: Repositories,
        now: @escaping @Sendable () -> Date = { .now },
        supportsTranslation: Bool = ContentModel.platformSupportsTranslation,
        isTranslationOn: @escaping @MainActor () -> Bool = { true },
        appLanguage: @escaping @Sendable () -> Locale.Language = { Locale.app.language },
        session: SessionModel? = nil, library: LibraryState? = nil,
        terms: ParticipationTerms? = nil,
        summarizer: (any PostSummarizer)? = nil, previewOwner: String? = nil
    ) {
        self.terms = terms
        self.reference = reference
        self.repositories = repositories
        self.now = now
        self.supportsTranslation = supportsTranslation
        self.isTranslationOn = isTranslationOn
        self.appLanguage = appLanguage
        self.session = session
        self.library = library
        self.summarizer = summarizer
        self.previewOwner = previewOwner
    }

    var currentDate: Date { now() }

    public var isLoading: Bool { phase == .loading }

    public var isUnavailable: Bool {
        if case .failed(.missingRecord) = phase { return true }
        guard phase == .loaded, let publication else { return false }
        return !publication.isPublished
    }

    public var failure: TablyError? {
        if case .failed(let error) = phase, error != .missingRecord { error } else { nil }
    }

    public var isEdited: Bool {
        guard let published = publication?.publishedAt, let updated = publication?.updatedAt else {
            return false
        }
        return updated.timeIntervalSince(published) > Self.editedThreshold
    }

    public var shareURL: URL? {
        guard phase == .loaded, !isUnavailable else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.tabnews.com.br"
        components.path = "/\(reference.username)/\(reference.slug)"
        return components.url
    }

    public var isComment: Bool { publication?.isComment ?? false }

    public func discussionRoot() async -> PublicationReference? {
        isOpeningDiscussion = true
        discussionError = nil
        defer { isOpeningDiscussion = false }
        do {
            return try await repositories.publications.root(of: reference).reference
        } catch is CancellationError {
            return nil
        } catch {
            discussionError = error as? TablyError ?? .onFetch
            return nil
        }
    }

    public func start() async {
        if phase != .loaded { await load() }
        await recordOpen()
        if commentsPhase != .loaded { await loadComments() }
    }

    public func load() async {
        request += 1
        let current = request
        if publication == nil { phase = .loading }
        do {
            let loaded = try await repositories.publications.publication(reference)
            let body = loaded.body ?? ""
            let title = loaded.isComment ? "" : loaded.title ?? ""
            let (parsed, language) = await Task.detached(priority: .userInitiated) {
                let parsed = MarkdownParser.parse(body)
                return (parsed, LanguageDetector.language(of: title + "\n" + parsed.plainText))
            }.value
            try Task.checkCancellation()
            guard current == request else { return }
            if parsed != document || loaded.title != publication?.title {
                forgetTranslation(of: .post)
                summaryState = .idle
            }
            publication = loaded
            document = parsed
            languages[.post] = language
            phase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == request, publication == nil else { return }
            phase = .failed(error as? TablyError ?? .onFetch)
        }
    }
}
