import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class VoicesModel {
    public struct Row: Identifiable, Hashable {
        public let voice: Voice
        public let state: VoiceModelState
        public let isChosen: Bool

        public var id: String { voice.id }
    }

    public struct Shelf: Identifiable, Hashable {
        public let language: VoiceLanguage
        public let rows: [Row]

        public var id: VoiceLanguage { language }
    }

    public let library: VoiceLibrary
    public var deletion: VoiceLanguage?
    public var renaming: String?
    public var newName = ""
    public var voiceDeletion: String?
    #if !os(tvOS)
        public var creation: VoiceCreationModel?
    #endif
    public var previewFailed = false
    public private(set) var playing: String?
    public private(set) var preparing: String?
    @ObservationIgnored private let player: any PreviewPlaying
    @ObservationIgnored private var previewTask: Task<Void, Never>?

    public init(library: VoiceLibrary, player: (any PreviewPlaying)? = nil) {
        self.library = library
        self.player = player ?? AudioPreviewPlayer()
    }

    public var shelves: [Shelf] {
        VoiceLanguage.allCases.compactMap { language in
            let voices = library.voices(for: language)
            guard !voices.isEmpty else { return nil }
            let state = library.model(for: language)
            let chosen = library.chosenVoice(for: language)?.id
            return Shelf(
                language: language,
                rows: voices.map {
                    Row(voice: $0, state: state, isChosen: state.isReady && $0.id == chosen)
                })
        }
    }

    public var isLoading: Bool { !library.isLoaded }

    public var isConfirmingDeletion: Bool {
        get { deletion != nil }
        set { if !newValue { deletion = nil } }
    }

    #if !os(tvOS)
        public var isCreatingVoice: Bool {
            get { creation != nil }
            set { if !newValue { creation = nil } }
        }

        public func startCreation() {
            stopPreview()
            creation = VoiceCreationModel(library: library)
        }
    #endif

    public var canCreateVoice: Bool {
        library.canCreateVoice && !library.readyLanguages.isEmpty
    }

    public var isRenaming: Bool {
        get { renaming != nil }
        set { if !newValue { renaming = nil } }
    }

    public var isConfirmingVoiceDeletion: Bool {
        get { voiceDeletion != nil }
        set { if !newValue { voiceDeletion = nil } }
    }

    public var canSaveName: Bool {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= OwnVoice.nameLimit
    }

    public func isOwn(_ row: Row) -> Bool { row.voice.ownID != nil }

    public func startRenaming(_ row: Row) {
        guard let id = row.voice.ownID else { return }
        newName = row.voice.name
        renaming = id
    }

    public func saveName() async {
        guard let id = renaming, canSaveName else { return }
        renaming = nil
        try? await library.renameVoice(id, to: newName)
    }

    public func confirmVoiceDeletion(of row: Row) {
        voiceDeletion = row.voice.ownID
    }

    public func deleteVoiceConfirmed() async {
        guard let id = voiceDeletion else { return }
        voiceDeletion = nil
        if let current = playing ?? preparing, current.hasPrefix(id) { stopPreview() }
        await library.deleteVoice(id)
    }

    public func load() async {
        await library.load()
    }

    @discardableResult
    public func activate(_ row: Row) -> Task<Void, Never>? {
        switch row.state {
        case .missing, .failed:
            return library.download(row.voice.language)
        case .downloading:
            library.cancel(row.voice.language)
        case .ready:
            library.choose(row.voice)
        }
        return nil
    }

    public func togglePreview(_ row: Row) {
        if playing == row.id || preparing == row.id {
            stopPreview()
            return
        }
        stopPreview()
        preparing = row.id
        let text = Self.previewText(for: row.voice.language)
        previewTask = Task {
            do {
                let clip = try await library.speak(text, with: row.voice)
                guard !Task.isCancelled else { return }
                preparing = nil
                playing = row.id
                player.play(clip.audio) { succeeded in
                    guard self.playing == row.id else { return }
                    self.playing = nil
                    if !succeeded { self.previewFailed = true }
                }
            } catch {
                guard !Task.isCancelled else { return }
                preparing = nil
                previewFailed = true
            }
        }
    }

    public func stopPreview() {
        previewTask?.cancel()
        previewTask = nil
        player.stop()
        playing = nil
        preparing = nil
    }

    public func confirmDeletion(of row: Row) {
        deletion = row.voice.language
    }

    public func deleteConfirmed() async {
        guard let language = deletion else { return }
        deletion = nil
        if shelves.first(where: { $0.language == language })?.rows.contains(where: {
            $0.id == playing || $0.id == preparing
        }) == true {
            stopPreview()
        }
        await library.deleteModel(language)
    }
}
