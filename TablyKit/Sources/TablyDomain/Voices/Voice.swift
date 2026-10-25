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
    public var ownID: String?

    public init(
        id: String, name: String, language: VoiceLanguage, kind: Kind, file: URL,
        ownID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.language = language
        self.kind = kind
        self.file = file
        self.ownID = ownID
    }
}

public struct OwnVoice: Identifiable, Hashable, Sendable {
    public static let limit = 10
    public static let nameLimit = 30
    public static let minimumDuration: TimeInterval = 5
    public static let maximumDuration: TimeInterval = 10

    public var id: String
    public var name: String
    public var created: Date
    public var reference: URL
    public var files: [VoiceLanguage: URL]

    public init(
        id: String, name: String, created: Date, reference: URL,
        files: [VoiceLanguage: URL] = [:]
    ) {
        self.id = id
        self.name = name
        self.created = created
        self.reference = reference
        self.files = files
    }

    public var voices: [Voice] {
        VoiceLanguage.allCases.compactMap { language in
            files[language].map {
                Voice(
                    id: "\(id)-\(language.rawValue)", name: name, language: language, kind: .own,
                    file: $0, ownID: id)
            }
        }
    }

    public func missingLanguages(among ready: [VoiceLanguage]) -> [VoiceLanguage] {
        ready.filter { files[$0] == nil }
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
