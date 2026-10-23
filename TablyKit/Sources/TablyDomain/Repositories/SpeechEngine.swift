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

public struct SpeechRequest: Hashable, Sendable {
    public let line: Int
    public let text: String
    public let voice: Voice

    public init(line: Int, text: String, voice: Voice) {
        self.line = line
        self.text = text
        self.voice = voice
    }
}

public struct SpeechFrame: Sendable {
    public static let sampleRate = 24_000

    public let line: Int
    public let samples: [Float]

    public init(line: Int, samples: [Float]) {
        self.line = line
        self.samples = samples
    }
}

public protocol SpeechEngine: Sendable {
    func downloadSize(of language: VoiceLanguage) -> Int
    func modelState(of language: VoiceLanguage) async -> VoiceModelState
    func downloadModel(
        for language: VoiceLanguage, progress: @escaping @Sendable (Double) -> Void
    ) async throws
    func deleteModel(for language: VoiceLanguage) async throws
    func speak(_ text: String, voice: Voice) async throws -> SpeechClip
    func warmUp(_ language: VoiceLanguage) async
    func stream(_ requests: [SpeechRequest]) -> AsyncThrowingStream<SpeechFrame, any Error>
    func cloneVoice(from reference: URL, language: VoiceLanguage, to file: URL) async throws
}

public final class MemorySpeechEngine: SpeechEngine {
    private struct State {
        var ready: [VoiceLanguage: Int] = [:]
        var failure: TablyError?
        var spoken: [String] = []
        var cloned: [VoiceLanguage] = []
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
        let duration = min(Double(text.count) / 15, 0.4)
        return SpeechClip(audio: Self.silence(seconds: duration), duration: duration)
    }

    public func warmUp(_ language: VoiceLanguage) async {}

    public var cloned: [VoiceLanguage] { state.withLock { $0.cloned } }

    public func cloneVoice(from reference: URL, language: VoiceLanguage, to file: URL) async throws
    {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        guard state.withLock({ $0.ready[language] != nil }) else { throw TablyError.missingRecord }
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([0]).write(to: file)
        state.withLock { $0.cloned.append(language) }
    }

    public func stream(_ requests: [SpeechRequest]) -> AsyncThrowingStream<SpeechFrame, any Error> {
        let failure = state.withLock { $0.failure }
        state.withLock { state in state.spoken.append(contentsOf: requests.map(\.text)) }
        return AsyncThrowingStream { continuation in
            if let failure {
                continuation.finish(throwing: failure)
                return
            }
            for request in requests {
                continuation.yield(
                    SpeechFrame(line: request.line, samples: Array(repeating: 0, count: 1_920)))
            }
            continuation.finish()
        }
    }

    static func silence(seconds: Double, rate: Int = 24_000) -> Data {
        func bytes<Value: FixedWidthInteger>(_ value: Value) -> Data {
            withUnsafeBytes(of: value.littleEndian) { Data($0) }
        }
        let size = UInt32(Int(seconds * Double(rate)) * 2)
        var data = Data("RIFF".utf8) + bytes(UInt32(36) + size) + Data("WAVE".utf8)
        data += Data("fmt ".utf8) + bytes(UInt32(16)) + bytes(UInt16(1)) + bytes(UInt16(1))
        data += bytes(UInt32(rate)) + bytes(UInt32(rate * 2)) + bytes(UInt16(2)) + bytes(UInt16(16))
        data += Data("data".utf8) + bytes(size) + Data(count: Int(size))
        return data
    }
}
