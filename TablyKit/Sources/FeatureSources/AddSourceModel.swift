import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class AddSourceModel {
    public var address = ""
    public var error: TablyError?
    public private(set) var isWorking = false
    public private(set) var addingSuggestion: String?
    public private(set) var importResult: String?
    public private(set) var didAdd = false
    public private(set) var announcement: String?
    @ObservationIgnored private var importTask: Task<Void, Never>?
    @ObservationIgnored public let library: SourceLibrary
    @ObservationIgnored private let isPro: @MainActor () -> Bool

    public init(library: SourceLibrary, isPro: @escaping @MainActor () -> Bool) {
        self.library = library
        self.isPro = isPro
    }

    public var canAddMore: Bool { library.canAdd(isPro: isPro()) }
    public var addressURL: URL? { SourceLibrary.url(from: address) }

    public var canSubmit: Bool {
        canAddMore && addressURL != nil && !isWorking && addingSuggestion == nil
    }

    public var suggestions: [SourceSuggestion] { SourceSuggestion.all }

    public func isAdded(_ suggestion: SourceSuggestion) -> Bool {
        library.contains(suggestion.feedURL)
    }

    public func isAdding(_ suggestion: SourceSuggestion) -> Bool {
        addingSuggestion == suggestion.id
    }

    public func canAdd(_ suggestion: SourceSuggestion) -> Bool {
        canAddMore && !isAdded(suggestion) && !isWorking && addingSuggestion == nil
    }

    public func submit() async {
        guard canSubmit, let url = addressURL else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            let source = try await library.add(url)
            address = ""
            didAdd = true
            announcement = String(appLocalized: "\(source.title) added")
        } catch let failure as TablyError {
            error = failure
        } catch {
            self.error = .unreadableFeed
        }
    }

    public func add(_ suggestion: SourceSuggestion) async {
        guard canAdd(suggestion) else { return }
        addingSuggestion = suggestion.id
        defer { addingSuggestion = nil }
        do {
            try await library.add(suggestion.feedURL)
            didAdd = true
            announcement = addedTitle(suggestion)
        } catch let failure as TablyError {
            error = failure
        } catch {
            self.error = .unreadableFeed
        }
    }

    public func importFile(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        let data = try? Data(contentsOf: url)
        if scoped { url.stopAccessingSecurityScopedResource() }
        guard let data else {
            error = .noFeedFound
            return
        }
        importTask?.cancel()
        importTask = Task { await importOPML(data) }
    }

    public func cancel() {
        importTask?.cancel()
        importTask = nil
    }

    public func importOPML(_ data: Data) async {
        let urls = OPML.feedURLs(in: data)
        guard !urls.isEmpty else {
            error = .noFeedFound
            return
        }
        isWorking = true
        defer { isWorking = false }
        var queue = urls[...]
        var added = 0
        var skipped = 0
        while !queue.isEmpty, !Task.isCancelled {
            let room = min(
                Self.importBatch,
                isPro() ? Self.importBatch : SourceLibrary.freeLimit - library.sources.count)
            guard room > 0 else { break }
            let batch = Array(queue.prefix(room))
            queue = queue.dropFirst(room)
            let results = await Self.add(batch, to: library)
            added += results.count { $0 }
            skipped += results.count { !$0 }
        }
        guard !Task.isCancelled else { return }
        skipped += queue.count
        didAdd = didAdd || added > 0
        importResult = importText(added: added, skipped: skipped)
        announcement = importResult
    }

    static let importBatch = 4

    private static func add(_ urls: [URL], to library: SourceLibrary) async -> [Bool] {
        await withTaskGroup(of: Bool.self) { group in
            for url in urls {
                group.addTask { await added(url, to: library) }
            }
            var results: [Bool] = []
            for await result in group { results.append(result) }
            return results
        }
    }

    private static func added(_ url: URL, to library: SourceLibrary) async -> Bool {
        (try? await library.add(url)) != nil
    }

    func importText(added: Int, skipped: Int) -> String {
        let addedText = String(appLocalized: "\(added) sources added.")
        return skipped == 0
            ? addedText : addedText + " " + String(appLocalized: "\(skipped) left out.")
    }

    public var title: String { String(appLocalized: "Add Source") }
    public var fieldTitle: String { String(appLocalized: "Website or feed address") }
    public var submitTitle: String { String(appLocalized: "Add") }
    public var suggestionsTitle: String { String(appLocalized: "Suggestions") }
    public var importTitle: String { String(appLocalized: "Import OPML") }
    public var doneTitle: String { String(appLocalized: "Done") }

    public var fieldFooter: String {
        canAddMore
            ? String(
                appLocalized:
                    "Paste a site or its feed. Tably finds the RSS or Atom feed on its own.")
            : limitText
    }

    public var limitText: String {
        String(
            appLocalized:
                "Free includes \(SourceLibrary.freeLimit) sources. Tably Pro has no limit.")
    }

    public var importFooter: String {
        importResult
            ?? String(appLocalized: "Bring the sources you follow in another RSS reader.")
    }

    public func addTitle(_ suggestion: SourceSuggestion) -> String {
        String(appLocalized: "Add \(suggestion.title)")
    }

    public func addingTitle(_ suggestion: SourceSuggestion) -> String {
        String(appLocalized: "Adding \(suggestion.title)")
    }

    public func addedTitle(_ suggestion: SourceSuggestion) -> String {
        String(appLocalized: "\(suggestion.title) added")
    }

    public func languageTitle(_ suggestion: SourceSuggestion) -> String {
        Locale.app.localizedString(forIdentifier: suggestion.language) ?? suggestion.language
    }
}
