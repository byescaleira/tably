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
        let count = library.installed.count
        guard count > 0 else { return String(appLocalized: "No voices downloaded yet") }
        let size = Self.size(library.installedSize)
        return "\(String(appLocalized: "\(count) voices downloaded")) · \(size)"
    }

    public var footer: String {
        String(
            appLocalized:
                "Voices run on this device, so nothing you listen to leaves it. They stay out of iCloud backups."
        )
    }

    public var failureTitle: String { String(appLocalized: "Couldn't Load the Voices") }

    public var previewFailureTitle: String { String(appLocalized: "Couldn't Play the Preview") }

    public var previewFailureMessage: String {
        String(appLocalized: "Check your connection and try again.")
    }

    public var retryTitle: String { String(appLocalized: "Try Again") }

    public var okTitle: String { String(appLocalized: "OK") }

    public var failurePlaceholder: VoiceItem {
        VoiceItem(
            id: "placeholder-1", name: "Luna", style: "Calm", kind: .character,
            language: .portuguese, size: 63_000_000)
    }

    public var inUseTitle: String { String(appLocalized: "In Use") }

    public var deleteTitle: String { String(appLocalized: "Delete") }

    public var deletionTitle: String {
        String(appLocalized: "Delete \(deletion?.name ?? "")?")
    }

    public var deletionMessage: String {
        let size = Self.size(deletion?.size ?? 0)
        return String(appLocalized: "This frees \(size). You can download it again anytime.")
    }

    public func languageTitle(_ language: VoiceLanguage) -> String {
        Locale.app.localizedString(forIdentifier: language.rawValue)?.capitalized(with: .app)
            ?? language.rawValue
    }

    public func detail(of item: VoiceItem) -> String {
        "\(item.style) · \(kindTitle(item.kind))"
    }

    public func kindTitle(_ kind: Voice.Kind) -> String {
        switch kind {
        case .recording: String(appLocalized: "Recorded voice")
        case .character: String(appLocalized: "Original character")
        }
    }

    public func status(of item: VoiceItem) -> String {
        let size = Self.size(item.size)
        switch item.state {
        case .available: return size
        case .downloading(let progress):
            let percent = progress.formatted(.percent.precision(.fractionLength(0)).locale(.app))
            return String(appLocalized: "Downloading · \(percent)")
        case .installed: return size
        case .update: return String(appLocalized: "Update available · \(size)")
        case .failed(let message): return message
        }
    }

    public func actionTitle(of item: VoiceItem) -> String {
        switch item.state {
        case .available: String(appLocalized: "Download")
        case .downloading: String(appLocalized: "Stop Download")
        case .installed: String(appLocalized: "Use This Voice")
        case .update: String(appLocalized: "Update")
        case .failed: String(appLocalized: "Try Again")
        }
    }

    public func actionSymbol(of item: VoiceItem) -> String {
        switch item.state {
        case .available, .update: "arrow.down.circle"
        case .downloading: "stop.circle"
        case .installed: "checkmark.circle"
        case .failed: "arrow.clockwise.circle"
        }
    }

    public func previewTitle(of item: VoiceItem) -> String {
        playing == item.id
            ? String(appLocalized: "Stop Preview") : String(appLocalized: "Play Preview")
    }

    public func previewSymbol(of item: VoiceItem) -> String {
        playing == item.id ? "stop.circle" : "play.circle"
    }

    public func kindSymbol(_ kind: Voice.Kind) -> String {
        switch kind {
        case .recording: "person.wave.2"
        case .character: "theatermasks"
        }
    }

    public func accessibilityLabel(of item: VoiceItem) -> String {
        [item.name, detail(of: item), status(of: item), item.isChosen ? inUseTitle : nil]
            .compactMap { $0 }.joined(separator: ", ")
    }

    public var placeholders: [VoiceItem] {
        [
            VoiceItem(
                id: "placeholder-1", name: "Luna", style: "Calm", kind: .character,
                language: .portuguese, size: 63_000_000),
            VoiceItem(
                id: "placeholder-2", name: "Ada", style: "Clear", kind: .recording,
                language: .english, size: 62_000_000),
        ]
    }

    static func size(_ bytes: Int) -> String {
        Int64(bytes).formatted(.byteCount(style: .file).locale(.app))
    }
}
