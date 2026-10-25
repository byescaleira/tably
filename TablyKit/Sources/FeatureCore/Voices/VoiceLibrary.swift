import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class VoiceLibrary {
    public private(set) var voices: [Voice] = []
    public private(set) var ownVoices: [OwnVoice] = []
    public private(set) var generating: Set<String> = []
    public private(set) var models: [VoiceLanguage: VoiceModelState] = [:]
    public private(set) var chosen: [VoiceLanguage: String]
    public private(set) var isLoaded = false
    @ObservationIgnored private let store: any VoiceStore
    @ObservationIgnored private let engine: any SpeechEngine
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var tasks: [VoiceLanguage: Task<Void, Never>] = [:]
    @ObservationIgnored private var completion: Task<Void, Never>?
    @ObservationIgnored private var standard: [Voice] = []

    public init(store: any VoiceStore, engine: any SpeechEngine, defaults: UserDefaults = .standard)
    {
        self.store = store
        self.engine = engine
        self.defaults = defaults
        let saved = defaults.dictionary(forKey: Key.chosen) as? [String: String] ?? [:]
        chosen = Dictionary(
            uniqueKeysWithValues: saved.compactMap { language, id in
                VoiceLanguage(rawValue: language).map { ($0, id) }
            })
    }

    public var readySize: Int {
        models.values.reduce(0) { total, state in
            if case .ready(let size) = state { total + size } else { total }
        }
    }

    public var readyLanguages: [VoiceLanguage] {
        VoiceLanguage.allCases.filter { models[$0]?.isReady == true }
    }

    public func voices(for language: VoiceLanguage) -> [Voice] {
        voices.filter { $0.language == language }
    }

    public func model(for language: VoiceLanguage) -> VoiceModelState {
        models[language] ?? .missing
    }

    public func downloadSize(of language: VoiceLanguage) -> Int {
        engine.downloadSize(of: language)
    }

    public func chosenVoice(for language: VoiceLanguage) -> Voice? {
        let list = voices(for: language)
        return list.first { $0.id == chosen[language] } ?? list.first
    }

    public var canCreateVoice: Bool { ownVoices.count < OwnVoice.limit }

    public func ownVoice(_ id: String?) -> OwnVoice? {
        ownVoices.first { $0.id == id }
    }

    public func load() async {
        standard = await store.voices()
        for language in VoiceLanguage.allCases where tasks[language] == nil {
            models[language] = await engine.modelState(of: language)
        }
        await reloadOwnVoices()
        isLoaded = true
        completeOwnVoices()
    }

    @discardableResult
    public func completeOwnVoices() -> Task<Void, Never>? {
        if let completion { return completion }
        guard nextMissing(skipping: []) != nil else { return nil }
        let task = Task {
            var attempted: Set<String> = []
            while let (voice, language) = nextMissing(skipping: attempted) {
                attempted.insert("\(voice.id)-\(language.rawValue)")
                generating.insert(voice.id)
                try? await generate(voice, in: language)
                await reloadOwnVoices()
                generating.remove(voice.id)
            }
            completion = nil
        }
        completion = task
        return task
    }

    public func createVoice(named name: String, reference: [Float]) async throws -> OwnVoice {
        guard canCreateVoice else { throw TablyError.notAllowed }
        let voice = try await store.createVoice(
            named: try Self.validName(name), reference: reference)
        generating.insert(voice.id)
        defer { generating.remove(voice.id) }
        do {
            for language in readyLanguages {
                try await generate(voice, in: language)
            }
        } catch {
            try? await store.deleteVoice(voice.id)
            await reloadOwnVoices()
            throw error
        }
        await reloadOwnVoices()
        return ownVoice(voice.id) ?? voice
    }

    public func renameVoice(_ id: String, to name: String) async throws {
        try await store.renameVoice(id, to: try Self.validName(name))
        await reloadOwnVoices()
    }

    private func generate(_ voice: OwnVoice, in language: VoiceLanguage) async throws {
        let file = FileManager.default.temporaryDirectory.appending(
            path: "\(UUID().uuidString).bin")
        do {
            try await engine.cloneVoice(from: voice.reference, language: language, to: file)
            try await store.installVoiceFile(file, of: voice.id, language: language)
        } catch {
            try? FileManager.default.removeItem(at: file)
            throw error
        }
    }

    private static func validName(_ name: String) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= OwnVoice.nameLimit else {
            throw TablyError.invalidInput("name")
        }
        return trimmed
    }

    public func deleteVoice(_ id: String) async {
        try? await store.deleteVoice(id)
        await reloadOwnVoices()
        for (language, chosenID) in chosen where !voices.contains(where: { $0.id == chosenID }) {
            chosen[language] = nil
        }
        saveChosen()
    }

    private func nextMissing(skipping attempted: Set<String>) -> (OwnVoice, VoiceLanguage)? {
        for voice in ownVoices {
            for language in voice.missingLanguages(among: readyLanguages)
            where !attempted.contains("\(voice.id)-\(language.rawValue)") {
                return (voice, language)
            }
        }
        return nil
    }

    private func reloadOwnVoices() async {
        ownVoices = await store.ownVoices()
        voices = standard + ownVoices.flatMap(\.voices)
    }

    @discardableResult
    public func download(_ language: VoiceLanguage) -> Task<Void, Never>? {
        guard tasks[language] == nil else { return nil }
        models[language] = .downloading(0)
        let task = Task { [engine] in
            do {
                try await engine.downloadModel(for: language) { value in
                    Task { @MainActor in self.report(value, for: language) }
                }
                models[language] = await engine.modelState(of: language)
                tasks[language] = nil
                completeOwnVoices()
                return
            } catch is CancellationError {
                models[language] = .missing
            } catch {
                models[language] = .failed(Self.message(for: error))
            }
            tasks[language] = nil
        }
        tasks[language] = task
        return task
    }

    public func cancel(_ language: VoiceLanguage) {
        tasks[language]?.cancel()
    }

    public func deleteModel(_ language: VoiceLanguage) async {
        cancel(language)
        try? await engine.deleteModel(for: language)
        models[language] = await engine.modelState(of: language)
    }

    public func choose(_ voice: Voice) {
        chosen[voice.language] = voice.id
        saveChosen()
    }

    private func saveChosen() {
        defaults.set(
            Dictionary(uniqueKeysWithValues: chosen.map { ($0.key.rawValue, $0.value) }),
            forKey: Key.chosen)
    }

    public func speak(_ text: String, with voice: Voice) async throws -> SpeechClip {
        try await engine.speak(text, voice: voice)
    }

    public func stream(_ requests: [SpeechRequest]) -> AsyncThrowingStream<SpeechFrame, any Error> {
        engine.stream(requests)
    }

    public func warmUp(_ language: VoiceLanguage) async {
        await engine.warmUp(language)
    }

    private func report(_ value: Double, for language: VoiceLanguage) {
        guard case .downloading(let current) = models[language],
            value >= current + 0.01 || value >= 1
        else { return }
        models[language] = .downloading(min(value, 1))
    }

    private static func message(for error: any Error) -> String {
        (error as? TablyError)?.errorDescription ?? TablyError.onFetch.errorDescription ?? ""
    }

    private enum Key {
        static let chosen = "tably.voices.chosen"
    }
}
