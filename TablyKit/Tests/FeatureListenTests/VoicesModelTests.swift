import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureListen

@MainActor
private final class FakePreviewPlayer: PreviewPlaying {
    private(set) var played: [URL] = []
    private(set) var stops = 0
    private var finished: (@MainActor (Bool) -> Void)?

    func play(_ url: URL, finished: @escaping @MainActor (Bool) -> Void) {
        played.append(url)
        self.finished = finished
    }

    func stop() {
        stops += 1
        finished = nil
    }

    func end(succeeded: Bool) {
        finished?(succeeded)
    }
}

@MainActor
struct VoicesModelTests {
    private let player = FakePreviewPlayer()
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard

    private func model(installed: [InstalledVoice] = []) async -> VoicesModel {
        let store = MemoryVoiceStore(catalog: .sample, installed: installed)
        let library = VoiceLibrary(store: store, defaults: defaults, appVersion: nil)
        let model = VoicesModel(library: library, player: player)
        await model.load()
        return model
    }

    @Test func groupsVoicesByLanguagePortugueseFirst() async {
        let voices = await model()
        #expect(voices.shelves.map(\.language) == [.portuguese, .english])
        #expect(voices.shelves[0].items.map(\.name) == ["Luna", "Rafa"])
        #expect(voices.storageText == "No voices downloaded yet")
    }

    @Test func downloadingThenTappingChoosesTheVoice() async throws {
        let voices = await model()
        let rafa = try #require(voices.shelves[0].items.last)
        await voices.activate(rafa)?.value
        let installed = try #require(voices.shelves[0].items.last)
        #expect(installed.state == .installed)
        #expect(installed.isChosen)
        #expect(voices.storageText.hasPrefix("1 "))
        #expect(voices.actionTitle(of: installed) == "Use This Voice")
    }

    @Test func anOutdatedVoiceOffersAnUpdate() async throws {
        let voices = await model(installed: VoiceCatalog.sampleInstalled)
        let ada = try #require(voices.shelves[1].items.first)
        #expect(ada.state == .update)
        #expect(voices.status(of: ada).hasPrefix("Update available"))
        #expect(voices.actionTitle(of: ada) == "Update")
    }

    @Test func previewPlaysStopsAndReportsFailure() async throws {
        let voices = await model()
        let luna = try #require(voices.shelves[0].items.first)
        voices.togglePreview(luna)
        #expect(voices.playing == "luna-pt")
        #expect(player.played == [luna.voice?.preview.url].compactMap { $0 })
        #expect(voices.previewTitle(of: luna) == "Stop Preview")
        voices.togglePreview(luna)
        #expect(voices.playing == nil)
        voices.togglePreview(luna)
        player.end(succeeded: false)
        #expect(voices.playing == nil)
        #expect(voices.previewFailed)
    }

    @Test func deletingAsksFirstAndFreesTheVoice() async throws {
        let voices = await model(installed: VoiceCatalog.sampleInstalled)
        let ada = try #require(voices.shelves[1].items.first)
        voices.confirmDeletion(of: ada)
        #expect(voices.isConfirmingDeletion)
        #expect(voices.deletionTitle == "Delete Ada?")
        await voices.deleteConfirmed()
        #expect(!voices.isConfirmingDeletion)
        #expect(voices.library.installed.isEmpty)
    }

    @Test func describesTheVoiceKind() async throws {
        let voices = await model()
        let luna = try #require(voices.shelves[0].items.first)
        #expect(voices.detail(of: luna) == "Calm · Original character")
        #expect(voices.kindSymbol(.recording) == "person.wave.2")
    }
}
