import AVFoundation
import Foundation

@MainActor
public protocol PreviewPlaying: AnyObject {
    func play(_ url: URL, finished: @escaping @MainActor (Bool) -> Void)
    func stop()
}

@MainActor
public final class AudioPreviewPlayer: PreviewPlaying {
    private var player: AVPlayer?
    private var observers: [any NSObjectProtocol] = []
    private var finished: (@MainActor (Bool) -> Void)?

    public init() {}

    public func play(_ url: URL, finished: @escaping @MainActor (Bool) -> Void) {
        stop()
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        let item = AVPlayerItem(url: url)
        let center = NotificationCenter.default
        observers = [
            center.addObserver(
                forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.end(succeeded: true) }
            },
            center.addObserver(
                forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.end(succeeded: false) }
            },
        ]
        self.finished = finished
        let player = AVPlayer(playerItem: item)
        self.player = player
        player.play()
        Task { [weak self] in
            let status = try? await item.asset.load(.isPlayable)
            if status != true { self?.end(succeeded: false) }
        }
    }

    public func stop() {
        player?.pause()
        player = nil
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        finished = nil
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setActive(
                false, options: .notifyOthersOnDeactivation)
        #endif
    }

    private func end(succeeded: Bool) {
        let finished = finished
        stop()
        finished?(succeeded)
    }
}
