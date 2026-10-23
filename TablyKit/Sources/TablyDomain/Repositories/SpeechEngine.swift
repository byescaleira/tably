import Foundation

public enum SpeechVoice: Hashable, Sendable {
    case bundled(String)
    case cloned(URL)
}

public struct SpeechClip: Sendable {
    public var audio: Data
    public var duration: TimeInterval

    public init(audio: Data, duration: TimeInterval) {
        self.audio = audio
        self.duration = duration
    }
}

public protocol SpeechEngine: Sendable {
    func prepare(_ language: VoiceLanguage) async throws
    func clone(_ audio: URL, language: VoiceLanguage, into file: URL) async throws
    func speak(_ text: String, language: VoiceLanguage, voice: SpeechVoice) async throws
        -> SpeechClip
}

public struct SilentSpeechEngine: SpeechEngine {
    public init() {}

    public func prepare(_ language: VoiceLanguage) async throws {}

    public func clone(_ audio: URL, language: VoiceLanguage, into file: URL) async throws {
        try Data().write(to: file)
    }

    public func speak(_ text: String, language: VoiceLanguage, voice: SpeechVoice) async throws
        -> SpeechClip
    {
        SpeechClip(audio: Data(), duration: 0)
    }
}
