import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureListen

@MainActor
struct OwnVoicesModelTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard

    private func model() async throws -> (VoicesModel, OwnVoice) {
        let library = VoiceLibrary(
            store: MemoryVoiceStore(), engine: MemorySpeechEngine(ready: [.english: 200]),
            defaults: defaults)
        await library.load()
        let voice = try await library.createVoice(
            named: "Rafa", reference: [Float](repeating: 0.1, count: 24_000 * 6))
        return (VoicesModel(library: library), voice)
    }

    @Test func ownVoicesShowInTheirLanguageAndCanBeRenamed() async throws {
        let (model, voice) = try await model()
        let row = try #require(model.shelves.first?.rows.first)
        #expect(model.isOwn(row))
        #expect(model.detail(of: row) == "Your voice")
        #expect(model.status(of: row) == "Ready")
        model.startRenaming(row)
        #expect(model.isRenaming)
        #expect(model.newName == "Rafa")
        model.newName = "  "
        #expect(!model.canSaveName)
        model.newName = "Rafael"
        await model.saveName()
        #expect(!model.isRenaming)
        #expect(model.library.ownVoice(voice.id)?.name == "Rafael")
    }

    @Test func deletingAsksFirstAndRemovesTheVoice() async throws {
        let (model, voice) = try await model()
        let row = try #require(model.shelves.first?.rows.first)
        model.confirmVoiceDeletion(of: row)
        #expect(model.isConfirmingVoiceDeletion)
        #expect(model.voiceDeletionTitle == "Delete Rafa?")
        await model.deleteVoiceConfirmed()
        #expect(model.library.ownVoice(voice.id) == nil)
        #expect(model.shelves.isEmpty)
    }
}
