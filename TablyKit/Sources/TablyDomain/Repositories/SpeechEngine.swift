import Foundation
import Synchronization

public struct SpeechClip: Sendable {
    public var audio: Data
    public var duration: TimeInterval

    public init(audio: Data, duration: TimeInterval) {
        self.audio = audio
        self.duration = duration
    }
}

public protocol VoiceStore: Sendable {
    func voices() async -> [Voice]
}

public protocol SpeechEngine: Sendable {
    func downloadSize(of language: VoiceLanguage) -> Int
    func modelState(of language: VoiceLanguage) async -> VoiceModelState
    func downloadModel(
        for language: VoiceLanguage, progress: @escaping @Sendable (Double) -> Void
    ) async throws
    func deleteModel(for language: VoiceLanguage) async throws
    func speak(_ text: String, voice: Voice) async throws -> SpeechClip
}

public struct MemoryVoiceStore: VoiceStore {
    private let list: [Voice]

    public init(_ voices: [Voice] = []) {
        list = voices
    }

    public func voices() async -> [Voice] { list }
}

public final class MemorySpeechEngine: SpeechEngine {
    private struct State {
        var ready: [VoiceLanguage: Int] = [:]
        var failure: TablyError?
        var spoken: [String] = []
    }

    private let state: Mutex<State>
    private let sizes: [VoiceLanguage: Int]

    public init(
        ready: [VoiceLanguage: Int] = [:],
        sizes: [VoiceLanguage: Int] = [.portuguese: 1_560_000_000, .english: 433_000_000]
    ) {
        state = Mutex(State(ready: ready))
        self.sizes = sizes
    }

    public var spoken: [String] { state.withLock { $0.spoken } }

    public func fail(with error: TablyError?) {
        state.withLock { $0.failure = error }
    }

    public func downloadSize(of language: VoiceLanguage) -> Int { sizes[language] ?? 0 }

    public func modelState(of language: VoiceLanguage) async -> VoiceModelState {
        state.withLock { $0.ready[language].map { .ready(size: $0) } ?? .missing }
    }

    public func downloadModel(
        for language: VoiceLanguage, progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        progress(0.5)
        progress(1)
        let size = downloadSize(of: language) / 2
        state.withLock { $0.ready[language] = size }
    }

    public func deleteModel(for language: VoiceLanguage) async throws {
        state.withLock { $0.ready[language] = nil }
    }

    public func speak(_ text: String, voice: Voice) async throws -> SpeechClip {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        state.withLock { $0.spoken.append(text) }
        return SpeechClip(audio: Data(), duration: Double(text.count) / 15)
    }
}
