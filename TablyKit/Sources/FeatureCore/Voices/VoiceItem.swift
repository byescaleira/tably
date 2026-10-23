import Foundation
import TablyDomain

public struct VoiceItem: Identifiable, Hashable, Sendable {
    public enum State: Hashable, Sendable {
        case available
        case downloading(Double)
        case installed
        case update
        case failed(String)
    }

    public let id: String
    public let name: String
    public let style: String
    public let kind: Voice.Kind
    public let language: VoiceLanguage
    public let size: Int
    public let voice: Voice?
    public let state: State
    public let isChosen: Bool
    public let isInstalled: Bool

    public init(
        id: String, name: String, style: String, kind: Voice.Kind, language: VoiceLanguage,
        size: Int, voice: Voice? = nil, state: State = .available, isChosen: Bool = false,
        isInstalled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.style = style
        self.kind = kind
        self.language = language
        self.size = size
        self.voice = voice
        self.state = state
        self.isChosen = isChosen
        self.isInstalled = isInstalled
    }

    static func shelf(
        catalog: [Voice], installed: [String: InstalledVoice], downloads: [String: Double],
        failures: [String: String], chosen: [VoiceLanguage: String]
    ) -> [VoiceItem] {
        let listed = catalog.map { voice in
            let current = installed[voice.id]
            let state: State =
                if let progress = downloads[voice.id] {
                    .downloading(progress)
                } else if let failure = failures[voice.id] {
                    .failed(failure)
                } else if let current {
                    current.revision < voice.revision ? .update : .installed
                } else {
                    .available
                }
            return VoiceItem(
                id: voice.id, name: voice.name, style: voice.style, kind: voice.kind,
                language: voice.language, size: current?.size ?? voice.downloadSize,
                voice: voice, state: state, isChosen: chosen[voice.language] == voice.id,
                isInstalled: current != nil)
        }
        let known = Set(catalog.map(\.id))
        let retired = installed.values.filter { !known.contains($0.id) }.map { voice in
            VoiceItem(
                id: voice.id, name: voice.name, style: voice.style, kind: voice.kind,
                language: voice.language, size: voice.size, voice: nil, state: .installed,
                isChosen: chosen[voice.language] == voice.id, isInstalled: true)
        }
        return (listed + retired).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}
