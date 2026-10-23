import Foundation

public enum VoiceLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case portuguese = "pt-BR"
    case english = "en"

    public var id: String { rawValue }
}

public struct Voice: Identifiable, Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable {
        case standard, own
    }

    public var id: String
    public var name: String
    public var language: VoiceLanguage
    public var kind: Kind
    public var file: URL

    public init(id: String, name: String, language: VoiceLanguage, kind: Kind, file: URL) {
        self.id = id
        self.name = name
        self.language = language
        self.kind = kind
        self.file = file
    }
}

public enum VoiceModelState: Hashable, Sendable {
    case missing
    case downloading(Double)
    case ready(size: Int)
    case failed(String)

    public var isReady: Bool {
        if case .ready = self { true } else { false }
    }
}
