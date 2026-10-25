import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureListen

@MainActor
private final class FakeRecorder: VoiceRecording {
    var samples: [Float] = []
    var denied = false
    private(set) var level: (@MainActor (Float) -> Void)?

    func start(level: @escaping @MainActor (Float) -> Void) async throws {
        if denied { throw TablyError.notAllowed }
        self.level = level
    }

    func stop() -> [Float] { samples }
}

private struct FakeImporter: VoiceImporting {
    let result: [Float]?

    func samples(from url: URL) async throws -> [Float] {
        guard let result else { throw TablyError.invalidInput("audio") }
        return result
    }
}

@MainActor
private final class SilentPlayer: PreviewPlaying {
    private(set) var played = 0

    func play(_ audio: Data, finished: @escaping @MainActor (Bool) -> Void) { played += 1 }

    func stop() {}
}

@MainActor
struct VoiceCreationModelTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard
    private let recorder = FakeRecorder()
    private let player = SilentPlayer()

    private func speech(seconds: Double) -> [Float] {
        (0..<Int(seconds * Double(VoiceSample.rate))).map { Float(sin(Double($0) / 9)) * 0.3 }
    }

    private func model(
        engine: MemorySpeechEngine = MemorySpeechEngine(ready: [.english: 200]),
        imported: [Float]? = nil
    ) async -> VoiceCreationModel {
        let library = VoiceLibrary(store: MemoryVoiceStore(), engine: engine, defaults: defaults)
        await library.load()
        return VoiceCreationModel(
            library: library, recorder: recorder, importer: FakeImporter(result: imported),
            player: player)
    }

    @Test func aRecordingGoesStraightToTheBestTenSeconds() async {
        let creation = await model()
        recorder.samples = speech(seconds: 13)
        await creation.record()
        #expect(creation.step == .recording)
        #expect(creation.isRecording)
        recorder.level?(0.1)
        #expect(creation.levels.count == 1)
        creation.stopRecording()
        #expect(creation.step == .excerpt)
        #expect(creation.window.count == 10 * VoiceSample.rate)
        #expect(creation.issues.isEmpty)
        #expect(creation.bars.count == VoiceCreationModel.barCount)
    }

    @Test func aShortOrDeniedRecordingExplainsWhy() async {
        let creation = await model()
        recorder.samples = speech(seconds: 3)
        await creation.record()
        creation.stopRecording()
        #expect(creation.step == .source)
        #expect(creation.failure == creation.tooShortMessage)
        recorder.denied = true
        await creation.record()
        #expect(creation.step == .source)
        #expect(creation.failure == creation.microphoneFailure)
    }

    @Test func importedAudioIsUsedOrExplained() async {
        let good = await model(imported: speech(seconds: 7))
        await good.importFile(URL(filePath: "/audio.m4a"))
        #expect(good.step == .excerpt)
        #expect(good.window.count == good.sample?.samples.count)
        let bad = await model()
        await bad.importFile(URL(filePath: "/movie.mov"))
        #expect(bad.step == .source)
        #expect(bad.failure == bad.importFailure)
    }

    @Test func theHighlightMovesWithinTheAudio() async {
        let creation = await model(imported: speech(seconds: 20))
        await creation.importFile(URL(filePath: "/audio.m4a"))
        creation.moveWindow(to: 0.9)
        #expect(creation.window.upperBound == creation.sample?.samples.count)
        creation.moveWindow(to: -1)
        #expect(creation.window.lowerBound == 0)
        #expect(creation.isSelected(bar: 0))
        #expect(!creation.isSelected(bar: VoiceCreationModel.barCount - 1))
    }

    @Test func consentAndANameComeBeforeTheVoiceIsMade() async {
        let creation = await model(imported: speech(seconds: 8))
        await creation.importFile(URL(filePath: "/audio.m4a"))
        await creation.next()
        #expect(creation.step == .consent)
        await creation.next()
        #expect(creation.step == .consent)
        creation.hasConsent = true
        await creation.next()
        #expect(creation.step == .name)
        creation.name = "   "
        #expect(!creation.canCreate)
        creation.name = String(repeating: "a", count: OwnVoice.nameLimit + 1)
        #expect(!creation.canCreate)
        creation.name = " Rafa "
        await creation.next()
        #expect(creation.step == .done)
        #expect(creation.created?.name == "Rafa")
        #expect(creation.library.voices(for: .english).contains { $0.name == "Rafa" })
        #expect(player.played == 1)
    }

    @Test func aFailedCreationStaysOnTheNameStep() async {
        let engine = MemorySpeechEngine(ready: [.english: 200])
        let creation = await model(engine: engine, imported: speech(seconds: 8))
        await creation.importFile(URL(filePath: "/audio.m4a"))
        await creation.next()
        creation.hasConsent = true
        await creation.next()
        engine.fail(with: .offline)
        await creation.next()
        #expect(creation.step == .name)
        #expect(creation.failure == TablyError.offline.errorDescription)
        #expect(creation.library.ownVoices.isEmpty)
        creation.back()
        #expect(creation.step == .consent)
    }

    @Test func theMeterAndTheDragFollowTheModel() async {
        let creation = await model(imported: speech(seconds: 20))
        #expect(creation.meterLevels.count == VoiceCreationModel.meterLength)
        await creation.importFile(URL(filePath: "/audio.m4a"))
        creation.dragWindow(at: 0, width: 200)
        #expect(creation.window.lowerBound == 0)
        creation.dragWindow(at: 200, width: 200)
        #expect(creation.window.upperBound == creation.sample?.samples.count)
    }
}
