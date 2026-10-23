import FeatureCore
import Foundation
import TablyDomain

extension VoicesModel {
    public var title: String { String(appLocalized: "Voices") }

    public var heroTitle: String { String(appLocalized: "Listen to Posts") }

    public var heroMessage: String {
        String(
            appLocalized:
                "Download a voice and Tably reads posts and comments out loud, right on this device."
        )
    }

    public var storageText: String {
        let count = library.readyLanguages.count
        guard count > 0 else { return String(appLocalized: "No voices downloaded yet") }
        let size = Self.size(library.readySize)
        return "\(String(appLocalized: "\(count) languages ready")) · \(size)"
    }

    public var footer: String {
        String(
            appLocalized:
                "Voices run on this device, so nothing you listen to leaves it. They stay out of iCloud backups."
        )
    }

    public var previewFailureTitle: String { String(appLocalized: "Couldn't Play the Preview") }

    public var previewFailureMessage: String {
        String(appLocalized: "Try again, or remove the download and get the voice again.")
    }

    public var okTitle: String { String(appLocalized: "OK") }

    public var inUseTitle: String { String(appLocalized: "In Use") }

    public var renameTitle: String { String(appLocalized: "Rename") }

    public var createVoiceTitle: String { String(appLocalized: "Create Your Voice") }

    public var createVoiceDetail: String {
        String(appLocalized: "Record or pick a few seconds of audio")
    }

    public var creationFooter: String {
        if library.readyLanguages.isEmpty {
            return String(appLocalized: "Download a language first to create your voice.")
        }
        if !library.canCreateVoice {
            return String(
                appLocalized:
                    "You can keep up to \(OwnVoice.limit) voices. Delete one to create another.")
        }
        return String(
            appLocalized:
                "Your voice is made on this device for every downloaded language and stays private."
        )
    }

    public var nameTitle: String { String(appLocalized: "Name") }

    public var saveTitle: String { String(appLocalized: "Save") }

    public var cancelTitle: String { String(appLocalized: "Cancel") }

    public var deleteVoiceTitle: String { String(appLocalized: "Delete Voice") }

    public var voiceDeletionTitle: String {
        let name = library.ownVoice(voiceDeletion)?.name ?? ""
        return String(appLocalized: "Delete \(name)?")
    }

    public var voiceDeletionMessage: String {
        String(
            appLocalized:
                "This voice leaves every language on this device. You can create it again anytime."
        )
    }

    public var deleteTitle: String { String(appLocalized: "Remove Download") }

    public var deletionTitle: String {
        let language = deletion.map(languageTitle) ?? ""
        return String(appLocalized: "Remove the \(language) Download?")
    }

    public var deletionMessage: String {
        let size: Int =
            if let deletion, case .ready(let size) = library.model(for: deletion) { size } else {
                0
            }
        return String(
            appLocalized:
                "This frees \(Self.size(size)). The voices stay and download again when you listen."
        )
    }

    public var placeholders: [Row] {
        [
            Row(
                voice: Voice(
                    id: "placeholder-pt", name: "Tabby", language: .portuguese, kind: .standard,
                    file: URL(filePath: "/")),
                state: .missing, isChosen: false),
            Row(
                voice: Voice(
                    id: "placeholder-en", name: "Tabby", language: .english, kind: .standard,
                    file: URL(filePath: "/")),
                state: .missing, isChosen: false),
        ]
    }

    public func languageTitle(_ language: VoiceLanguage) -> String {
        Locale.app.localizedString(forIdentifier: language.rawValue)?.capitalized(with: .app)
            ?? language.rawValue
    }

    public func detail(of row: Row) -> String {
        switch row.voice.kind {
        case .standard: String(appLocalized: "Standard voice")
        case .own: String(appLocalized: "Your voice")
        }
    }

    public func status(of row: Row) -> String {
        switch row.state {
        case .missing:
            let size = Self.size(library.downloadSize(of: row.voice.language))
            return String(appLocalized: "\(size) to download")
        case .downloading(let progress):
            let percent = progress.formatted(.percent.precision(.fractionLength(0)).locale(.app))
            return String(appLocalized: "Downloading · \(percent)")
        case .ready(let size):
            if preparing == row.id { return String(appLocalized: "Preparing the voice…") }
            if isOwn(row) { return String(appLocalized: "Ready") }
            return String(appLocalized: "Ready · \(Self.size(size))")
        case .failed(let message):
            return message
        }
    }

    public func actionTitle(of row: Row) -> String {
        switch row.state {
        case .missing: String(appLocalized: "Download")
        case .downloading: String(appLocalized: "Stop Download")
        case .ready: String(appLocalized: "Use This Voice")
        case .failed: String(appLocalized: "Try Again")
        }
    }

    public func actionSymbol(of row: Row) -> String {
        switch row.state {
        case .missing: "arrow.down.circle"
        case .downloading: "stop.circle"
        case .ready: "checkmark.circle"
        case .failed: "arrow.clockwise.circle"
        }
    }

    public func previewTitle(of row: Row) -> String {
        playing == row.id || preparing == row.id
            ? String(appLocalized: "Stop Preview") : String(appLocalized: "Play Preview")
    }

    public func previewSymbol(of row: Row) -> String {
        playing == row.id || preparing == row.id ? "stop.circle" : "play.circle"
    }

    public func kindSymbol(_ kind: Voice.Kind) -> String {
        switch kind {
        case .standard: "person.wave.2"
        case .own: "mic"
        }
    }

    public func accessibilityLabel(of row: Row) -> String {
        [row.voice.name, detail(of: row), status(of: row), row.isChosen ? inUseTitle : nil]
            .compactMap { $0 }.joined(separator: ", ")
    }

    static func previewText(for language: VoiceLanguage) -> String {
        switch language {
        case .portuguese: "Olá! Eu vou ler os posts e os comentários do TabNews para você."
        case .english: "Hi! I'll read TabNews posts and comments out loud for you."
        }
    }

    static func size(_ bytes: Int) -> String {
        Int64(bytes).formatted(.byteCount(style: .file).locale(.app))
    }
}
