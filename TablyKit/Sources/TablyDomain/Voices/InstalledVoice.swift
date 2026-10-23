import Foundation

public struct InstalledVoice: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var revision: Int
    public var name: String
    public var language: VoiceLanguage
    public var style: String
    public var kind: Voice.Kind
    public var size: Int
    public var installedAt: Date

    public init(_ voice: Voice, size: Int, installedAt: Date = .now) {
        id = voice.id
        revision = voice.revision
        name = voice.name
        language = voice.language
        style = voice.style
        kind = voice.kind
        self.size = size
        self.installedAt = installedAt
    }
}

public struct VoiceFiles: Hashable, Sendable {
    public var model: URL
    public var tokens: URL
    public var phonemizer: URL

    public init(model: URL, tokens: URL, phonemizer: URL) {
        self.model = model
        self.tokens = tokens
        self.phonemizer = phonemizer
    }
}
