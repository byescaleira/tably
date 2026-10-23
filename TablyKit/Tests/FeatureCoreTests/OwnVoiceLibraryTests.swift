import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct OwnVoiceLibraryTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard
    private let reference = [Float](repeating: 0.1, count: 24_000 * 6)
    private let tabby = Voice(
        id: "tabby-en", name: "Tabby", language: .english, kind: .standard,
        file: URL(filePath: "/voices/en.bin"))

    private func library(_ engine: MemorySpeechEngine) async -> VoiceLibrary {
        let library = VoiceLibrary(
            store: MemoryVoiceStore([tabby]), engine: engine, defaults: defaults)
        await library.load()
        return library
    }

    @Test func aNewVoiceIsMadeForEveryDownloadedLanguage() async throws {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = await library(engine)
        let voice = try await library.createVoice(named: "Rafa", reference: reference)
        #expect(engine.cloned == [.english])
        #expect(voice.files.keys.sorted { $0.rawValue < $1.rawValue } == [.english])
        let own = library.voices(for: .english).filter { $0.kind == .own }
        #expect(own.map(\.name) == ["Rafa"])
        #expect(own.first?.ownID == voice.id)
        #expect(library.voices(for: .portuguese).isEmpty)
        #expect(library.generating.isEmpty)
    }

    @Test func aLanguageDownloadedLaterGetsTheVoiceToo() async throws {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = await library(engine)
        _ = try await library.createVoice(named: "Rafa", reference: reference)
        await library.download(.portuguese)?.value
        await library.completeOwnVoices()?.value
        #expect(engine.cloned == [.english, .portuguese])
        #expect(library.voices(for: .portuguese).map(\.name) == ["Rafa"])
    }

    @Test func aFailedCloneLeavesNoHalfMadeVoice() async {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = await library(engine)
        engine.fail(with: .offline)
        await #expect(throws: TablyError.offline) {
            _ = try await library.createVoice(named: "Rafa", reference: reference)
        }
        #expect(library.ownVoices.isEmpty)
    }

    @Test func renamingAndDeletingKeepTheChoiceConsistent() async throws {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = await library(engine)
        let voice = try await library.createVoice(named: "Rafa", reference: reference)
        let row = try #require(library.voices(for: .english).first { $0.ownID == voice.id })
        library.choose(row)
        try await library.renameVoice(voice.id, to: "  Rafael ")
        #expect(library.chosenVoice(for: .english)?.name == "Rafael")
        await #expect(throws: TablyError.invalidInput("name")) {
            try await library.renameVoice(voice.id, to: " ")
        }
        await library.deleteVoice(voice.id)
        #expect(library.ownVoices.isEmpty)
        #expect(library.chosen[.english] == nil)
        #expect(library.chosenVoice(for: .english)?.id == "tabby-en")
    }

    @Test func stopsAtTheLimit() async throws {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let library = await library(engine)
        for index in 0..<OwnVoice.limit {
            _ = try await library.createVoice(named: "Voice \(index)", reference: reference)
        }
        #expect(!library.canCreateVoice)
        await #expect(throws: TablyError.notAllowed) {
            _ = try await library.createVoice(named: "One more", reference: reference)
        }
    }
}
