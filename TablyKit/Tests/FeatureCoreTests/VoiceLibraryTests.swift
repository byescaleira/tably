import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct VoiceLibraryTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard

    private func voice(
        _ id: String, revision: Int = 1, language: VoiceLanguage = .portuguese,
        minimumApp: String? = nil
    ) -> Voice {
        let file = VoiceFile(
            url: URL(filePath: "/voices/\(id)"), size: 100,
            sha256: String(repeating: "a", count: 64)
        )
        return Voice(
            id: id, revision: revision, name: id.capitalized, language: language, style: "Calm",
            kind: .character, model: file, tokens: file, preview: file,
            minimumApp: minimumApp.flatMap(AppVersion.init))
    }

    private func catalog(_ voices: [Voice]) -> VoiceCatalog {
        VoiceCatalog(
            phonemizer: VoicePhonemizer(
                url: URL(filePath: "/voices/phonemizer.zip"), size: 10,
                sha256: String(repeating: "b", count: 64), revision: 1),
            voices: voices)
    }

    @Test func listsEachVoiceWithItsState() async {
        let installedOld = InstalledVoice(voice("luna", revision: 1), size: 90)
        let retired = InstalledVoice(voice("velha"), size: 80)
        let store = MemoryVoiceStore(
            catalog: catalog([voice("luna", revision: 2), voice("rafa")]),
            installed: [installedOld, retired])
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await library.load()
        #expect(library.phase == .loaded)
        let states = Dictionary(uniqueKeysWithValues: library.items.map { ($0.id, $0.state) })
        #expect(states == ["luna": .update, "rafa": .available, "velha": .installed])
        #expect(library.items.first { $0.id == "velha" }?.voice == nil)
        #expect(library.installedSize == 170)
        #expect(library.chosen[.portuguese] != nil)
    }

    @Test func hidesVoicesForANewerApp() async {
        let store = MemoryVoiceStore(
            catalog: catalog([voice("luna"), voice("nova", minimumApp: "3.0")]))
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: AppVersion("2.0"))
        await library.load()
        #expect(library.items.map(\.id) == ["luna"])
    }

    @Test func theFirstVoiceOfALanguageIsChosenAndRemembered() async {
        let store = MemoryVoiceStore(
            catalog: catalog([voice("luna"), voice("rafa"), voice("ada", language: .english)]))
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await library.load()
        await library.install(voice("luna"))?.value
        await library.install(voice("rafa"))?.value
        await library.install(voice("ada", language: .english))?.value
        #expect(library.chosen == [.portuguese: "luna", .english: "ada"])
        library.choose("rafa")
        #expect(library.chosenVoice(for: .portuguese)?.id == "rafa")
        let reopened = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        #expect(reopened.chosen[.portuguese] == "rafa")
    }

    @Test func deletingTheChosenVoicePicksAnotherOfTheSameLanguage() async {
        let store = MemoryVoiceStore(catalog: catalog([voice("luna"), voice("rafa")]))
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await library.load()
        await library.install(voice("luna"))?.value
        await library.install(voice("rafa"))?.value
        await library.delete("luna")
        #expect(library.chosen[.portuguese] == "rafa")
        await library.delete("rafa")
        #expect(library.chosen[.portuguese] == nil)
        #expect(await store.installed().isEmpty)
    }

    @Test func aFailedDownloadShowsItsReason() async {
        let store = MemoryVoiceStore(catalog: catalog([voice("luna")]))
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await library.load()
        store.fail(with: .damagedDownload)
        await library.install(voice("luna"))?.value
        #expect(
            library.items.first?.state
                == .failed(TablyError.damagedDownload.errorDescription ?? ""))
        #expect(library.downloads.isEmpty)
    }

    @Test func aCatalogFailureOnlyShowsWithoutAnEarlierCatalog() async {
        let store = MemoryVoiceStore(catalog: catalog([voice("luna")]))
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await library.load()
        store.fail(with: .offline)
        await library.load(refresh: true)
        #expect(library.phase == .loaded)
        let empty = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        await empty.load()
        #expect(empty.phase == .failed(TablyError.offline.errorDescription ?? ""))
    }
}
