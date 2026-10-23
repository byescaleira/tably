import Foundation

public struct VoiceFile: Codable, Hashable, Sendable {
    public var url: URL
    public var size: Int
    public var sha256: String

    public init(url: URL, size: Int, sha256: String) {
        self.url = url
        self.size = size
        self.sha256 = sha256
    }
}

public enum VoiceLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case portuguese = "pt-BR"
    case english = "en"

    public var id: String { rawValue }
}

public struct Voice: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case recording, character
    }

    public var id: String
    public var revision: Int
    public var name: String
    public var language: VoiceLanguage
    public var style: String
    public var kind: Kind
    public var model: VoiceFile
    public var tokens: VoiceFile
    public var preview: VoiceFile
    public var minimumApp: AppVersion?

    public init(
        id: String, revision: Int, name: String, language: VoiceLanguage, style: String,
        kind: Kind, model: VoiceFile, tokens: VoiceFile, preview: VoiceFile,
        minimumApp: AppVersion? = nil
    ) {
        self.id = id
        self.revision = revision
        self.name = name
        self.language = language
        self.style = style
        self.kind = kind
        self.model = model
        self.tokens = tokens
        self.preview = preview
        self.minimumApp = minimumApp
    }

    public var downloadSize: Int { model.size + tokens.size }

    public func runs(on version: AppVersion?) -> Bool {
        guard let minimumApp, let version else { return true }
        return version >= minimumApp
    }
}

public struct VoicePhonemizer: Codable, Hashable, Sendable {
    public var url: URL
    public var size: Int
    public var sha256: String
    public var revision: Int

    public init(url: URL, size: Int, sha256: String, revision: Int) {
        self.url = url
        self.size = size
        self.sha256 = sha256
        self.revision = revision
    }

    public var file: VoiceFile { VoiceFile(url: url, size: size, sha256: sha256) }
}

public struct VoiceCatalog: Codable, Hashable, Sendable {
    public static let supportedVersion = 1

    public var phonemizer: VoicePhonemizer
    public var voices: [Voice]

    public init(phonemizer: VoicePhonemizer, voices: [Voice]) {
        self.phonemizer = phonemizer
        self.voices = voices
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .version)
        guard version == Self.supportedVersion else {
            throw DecodingError.dataCorruptedError(
                forKey: .version, in: container, debugDescription: "Unsupported catalog \(version)")
        }
        phonemizer = try container.decode(VoicePhonemizer.self, forKey: .phonemizer)
        voices = try container.decode([Lossy<Voice>].self, forKey: .voices).compactMap(\.value)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.supportedVersion, forKey: .version)
        try container.encode(phonemizer, forKey: .phonemizer)
        try container.encode(voices, forKey: .voices)
    }

    public func available(on version: AppVersion?) -> [Voice] {
        voices.filter { $0.runs(on: version) }
    }

    private enum CodingKeys: String, CodingKey {
        case version, phonemizer, voices
    }
}

private struct Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        value = try? Value(from: decoder)
    }
}
