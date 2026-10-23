import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class VoicesModel {
    public struct Shelf: Identifiable, Hashable {
        public let language: VoiceLanguage
        public let items: [VoiceItem]

        public var id: VoiceLanguage { language }
    }

    public let library: VoiceLibrary
    public var deletion: VoiceItem?
    public var previewFailed = false
    public private(set) var playing: String?
    @ObservationIgnored private let player: any PreviewPlaying

    public init(library: VoiceLibrary, player: (any PreviewPlaying)? = nil) {
        self.library = library
        self.player = player ?? AudioPreviewPlayer()
    }

    public var shelves: [Shelf] {
        let items = library.items
        return VoiceLanguage.allCases.compactMap { language in
            let voices = items.filter { $0.language == language }
            return voices.isEmpty ? nil : Shelf(language: language, items: voices)
        }
    }

    public var isLoading: Bool {
        library.phase == .loading || (library.phase == .idle && library.catalog == nil)
    }

    public var failure: String? {
        if case .failed(let message) = library.phase { message } else { nil }
    }

    public var isConfirmingDeletion: Bool {
        get { deletion != nil }
        set { if !newValue { deletion = nil } }
    }

    public func load() async {
        await library.load()
    }

    public func refresh() async {
        await library.load(refresh: true)
    }

    @discardableResult
    public func activate(_ item: VoiceItem) -> Task<Void, Never>? {
        switch item.state {
        case .available, .update, .failed:
            return item.voice.flatMap { library.install($0) }
        case .installed:
            library.choose(item.id)
        case .downloading:
            library.cancel(item.id)
        }
        return nil
    }

    public func togglePreview(_ item: VoiceItem) {
        if playing == item.id {
            player.stop()
            playing = nil
            return
        }
        guard let url = item.voice?.preview.url else { return }
        playing = item.id
        player.play(url) { [weak self] succeeded in
            guard let self, playing == item.id else { return }
            playing = nil
            if !succeeded { previewFailed = true }
        }
    }

    public func stopPreview() {
        player.stop()
        playing = nil
    }

    public func confirmDeletion(of item: VoiceItem) {
        deletion = item
    }

    public func deleteConfirmed() async {
        guard let item = deletion else { return }
        deletion = nil
        if playing == item.id { stopPreview() }
        await library.delete(item.id)
    }
}
