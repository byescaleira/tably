import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureListen

@MainActor
private final class FakePreviewPlayer: PreviewPlaying {
    private(set) var played = 0
    private var finished: (@MainActor (Bool) -> Void)?

    func play(_ audio: Data, finished: @escaping @MainActor (Bool) -> Void) {
        played += 1
        self.finished = finished
    }

    func stop() {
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
    private let voices = [
        Voice(
            id: "tabby-pt-BR", name: "Tabby", language: .portuguese, kind: .standard,
            file: URL(filePath: "/voices/pt.bin")),
        Voice(
            id: "tabby-en", name: "Tabby", language: .english, kind: .standard,
            file: URL(filePath: "/voices/en.bin")),
    ]

    private func model(_ engine: MemorySpeechEngine) async -> VoicesModel {
        let library = VoiceLibrary(
            store: MemoryVoiceStore(voices), engine: engine, defaults: defaults)
        let model = VoicesModel(library: library, player: player)
        await model.load()
        return model
    }

    @Test func groupsVoicesByLanguageWithTheirModelState() async {
        let model = await model(MemorySpeechEngine(ready: [.english: 275_000_000]))
        #expect(model.shelves.map(\.language) == [.portuguese, .english])
        let portuguese = model.shelves[0].rows[0]
        #expect(portuguese.state == .missing)
        #expect(model.actionTitle(of: portuguese) == "Download")
        #expect(model.status(of: portuguese).hasSuffix("to download"))
        let english = model.shelves[1].rows[0]
        #expect(english.isChosen)
        #expect(model.status(of: english).hasPrefix("Ready"))
        #expect(model.storageText.hasPrefix("1 "))
    }

    @Test func downloadingThenTappingChoosesTheVoice() async {
        let model = await model(MemorySpeechEngine())
        await model.activate(model.shelves[0].rows[0])?.value
        let row = model.shelves[0].rows[0]
        #expect(row.state.isReady)
        #expect(row.isChosen)
        #expect(model.detail(of: row) == "Standard voice")
    }

    @Test func previewSpeaksOnTheDeviceAndReportsFailure() async {
        let engine = MemorySpeechEngine(ready: [.portuguese: 900])
        let model = await model(engine)
        let row = model.shelves[0].rows[0]
        model.togglePreview(row)
        #expect(model.preparing == row.id)
        while model.preparing != nil { await Task.yield() }
        #expect(model.playing == row.id)
        #expect(player.played == 1)
        #expect(engine.spoken.first?.hasPrefix("Olá") == true)
        player.end(succeeded: false)
        #expect(model.playing == nil)
        #expect(model.previewFailed)
    }

    @Test func removingADownloadAsksFirst() async {
        let model = await model(MemorySpeechEngine(ready: [.portuguese: 900_000_000]))
        model.confirmDeletion(of: model.shelves[0].rows[0])
        #expect(model.isConfirmingDeletion)
        #expect(model.deletionTitle == "Remove the Portuguese (Brazil) Download?")
        await model.deleteConfirmed()
        #expect(!model.isConfirmingDeletion)
        #expect(model.shelves[0].rows[0].state == .missing)
    }
}
