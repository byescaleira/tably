import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class VoiceLibrary {
    public private(set) var voices: [Voice] = []
    public private(set) var models: [VoiceLanguage: VoiceModelState] = [:]
    public private(set) var chosen: [VoiceLanguage: String]
    public private(set) var isLoaded = false
    @ObservationIgnored private let store: any VoiceStore
    @ObservationIgnored private let engine: any SpeechEngine
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var tasks: [VoiceLanguage: Task<Void, Never>] = [:]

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

    public func load() async {
        voices = await store.voices()
        for language in VoiceLanguage.allCases where tasks[language] == nil {
            models[language] = await engine.modelState(of: language)
        }
        isLoaded = true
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
