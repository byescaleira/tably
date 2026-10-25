import AVFoundation
import Foundation

@MainActor
public protocol PreviewPlaying: AnyObject {
    func play(_ audio: Data, finished: @escaping @MainActor (Bool) -> Void)
    func stop()
}

@MainActor
public final class AudioPreviewPlayer: NSObject, PreviewPlaying, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private var finished: (@MainActor (Bool) -> Void)?

    override public init() {
        super.init()
    }

    public func play(_ audio: Data, finished: @escaping @MainActor (Bool) -> Void) {
        stop()
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        guard let player = try? AVAudioPlayer(data: audio) else {
            finished(false)
            return
        }
        self.finished = finished
        self.player = player
        player.delegate = self
        if !player.play() { end(succeeded: false) }
    }

    public func stop() {
        player?.stop()
        player = nil
        finished = nil
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setActive(
                false, options: .notifyOthersOnDeactivation)
        #endif
    }

    nonisolated public func audioPlayerDidFinishPlaying(
        _ player: AVAudioPlayer, successfully flag: Bool
    ) {
        Task { @MainActor in self.end(succeeded: flag) }
    }

    private func end(succeeded: Bool) {
        let finished = finished
        stop()
        finished?(succeeded)
    }
}
