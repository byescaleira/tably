import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SourcesModel {
    public let library: SourceLibrary
    public var isAdding = false
    @ObservationIgnored private let isPro: @MainActor () -> Bool

    @ObservationIgnored private let filters: LibraryState?

    public init(
        library: SourceLibrary, filters: LibraryState? = nil,
        isPro: @escaping @MainActor () -> Bool
    ) {
        self.library = library
        self.filters = filters
        self.isPro = isPro
    }

    public var articles: [SourceArticle] {
        guard let filters, filters.filters(.sources) else { return library.articles }
        return library.articles.filter { !filters.isMuted($0.title, in: .sources) }
    }
    public var now: Date { library.currentDate }
    public var isLoading: Bool { !library.isLoaded || (library.isRefreshing && articles.isEmpty) }
    public var showsEmptyState: Bool { library.isEmpty }
    public var failure: TablyError? { library.failure }
    public var isProOn: Bool { isPro() }
    public var canAdd: Bool { library.canAdd(isPro: isPro()) }
    public var showsManage: Bool { !library.sources.isEmpty }

    public func start() async {
        await library.refreshIfStale()
    }

    public func refresh() async {
        await library.refresh()
    }

    public func add() {
        isAdding = true
    }

    public var title: String { String(appLocalized: "Sources") }
    public var addTitle: String { String(appLocalized: "Add Source") }
    public var manageTitle: String { String(appLocalized: "Manage Sources") }
    public var emptyTitle: String { String(appLocalized: "Add Your Sources") }

    public var emptyDescription: String {
        let text = String(
            appLocalized:
                "Follow blogs, newsletters and sites with RSS right beside TabNews. TabNews stays the main feed."
        )
        #if os(tvOS)
            return text + " " + addElsewhereText
        #else
            return text
        #endif
    }

    public var addElsewhereText: String {
        String(appLocalized: "Add sources on iPhone, iPad or Mac.")
    }

    public var failureTitle: String {
        failure == .offline
            ? String(appLocalized: "No connection")
            : String(appLocalized: "Couldn't load your sources")
    }

    public var failureMessage: String { failure?.errorDescription ?? "" }
    public var retryTitle: String { String(appLocalized: "Try Again") }

    public var examples: [SourceArticleSummary] {
        [
            SourceArticle(
                id: "example-1", sourceID: "example", sourceTitle: "Swift.org Blog",
                title: String(appLocalized: "What's new in Swift"),
                publishedAt: now.addingTimeInterval(-3_600),
                summary: String(appLocalized: "The highlights of the latest release.")),
            SourceArticle(
                id: "example-2", sourceID: "example", sourceTitle: "Tecnoblog",
                title: String(appLocalized: "The week in tech"),
                publishedAt: now.addingTimeInterval(-86_400)),
        ].map { SourceArticleSummary($0, now: now) }
    }
}
