import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct VoiceLibraryTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard

    private func voice(_ id: String, language: VoiceLanguage = .portuguese) -> Voice {
        Voice(
            id: id, name: id.capitalized, language: language, kind: .standard,
            file: URL(filePath: "/voices/\(id).bin"))
    }

    private func library(_ engine: MemorySpeechEngine, voices: [Voice]) -> VoiceLibrary {
        VoiceLibrary(store: MemoryVoiceStore(voices), engine: engine, defaults: defaults)
    }

    @Test func loadsVoicesAndTheModelOfEachLanguage() async {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = library(
            engine, voices: [voice("tabby-pt"), voice("tabby-en", language: .english)])
        await library.load()
        #expect(library.isLoaded)
        #expect(library.model(for: .portuguese) == .missing)
        #expect(library.model(for: .english) == .ready(size: 200))
        #expect(library.readyLanguages == [.english])
        #expect(library.readySize == 200)
        #expect(library.voices(for: .portuguese).map(\.id) == ["tabby-pt"])
    }

    @Test func downloadingAModelMakesItReady() async {
        let engine = MemorySpeechEngine(sizes: [.portuguese: 1_000])
        let library = library(engine, voices: [voice("tabby-pt")])
        await library.load()
        await library.download(.portuguese)?.value
        #expect(library.model(for: .portuguese) == .ready(size: 500))
        #expect(library.chosenVoice(for: .portuguese)?.id == "tabby-pt")
    }

    @Test func aFailedDownloadShowsItsReason() async {
        let engine = MemorySpeechEngine()
        engine.fail(with: .offline)
        let library = library(engine, voices: [voice("tabby-pt")])
        await library.load()
        await library.download(.portuguese)?.value
        #expect(
            library.model(for: .portuguese) == .failed(TablyError.offline.errorDescription ?? ""))
    }

    @Test func deletingAModelAsksToDownloadAgain() async {
        let engine = MemorySpeechEngine(ready: [.portuguese: 900])
        let library = library(engine, voices: [voice("tabby-pt")])
        await library.load()
        await library.deleteModel(.portuguese)
        #expect(library.model(for: .portuguese) == .missing)
        #expect(library.readySize == 0)
    }

    @Test func theChosenVoiceIsRememberedPerLanguage() async {
        let engine = MemorySpeechEngine(ready: [.portuguese: 900])
        let voices = [voice("tabby-pt"), voice("luna-pt")]
        let library = library(engine, voices: voices)
        await library.load()
        #expect(library.chosenVoice(for: .portuguese)?.id == "tabby-pt")
        library.choose(voices[1])
        let reopened = VoiceLibrary(
            store: MemoryVoiceStore(voices), engine: engine, defaults: defaults)
        await reopened.load()
        #expect(reopened.chosenVoice(for: .portuguese)?.id == "luna-pt")
    }

    @Test func speaksWithTheEngine() async throws {
        let engine = MemorySpeechEngine(ready: [.portuguese: 900])
        let library = library(engine, voices: [voice("tabby-pt")])
        let clip = try await library.speak("Olá", with: voice("tabby-pt"))
        #expect(engine.spoken == ["Olá"])
        #expect(clip.duration > 0)
    }
}
