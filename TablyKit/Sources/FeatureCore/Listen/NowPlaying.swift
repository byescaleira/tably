import AVFoundation
import Foundation
import MediaPlayer
import TablyDomain

@MainActor
final class NowPlaying {
    struct Actions {
        let play: @MainActor () -> Void
        let pause: @MainActor () -> Void
        let toggle: @MainActor () -> Void
        let next: @MainActor () -> Void
        let previous: @MainActor () -> Void
    }

    private var targets: [(MPRemoteCommand, Any)] = []
    private var observers: [any NSObjectProtocol] = []

    func attach(_ actions: Actions) {
        guard targets.isEmpty else { return }
        let center = MPRemoteCommandCenter.shared()
        register(center.playCommand, actions.play)
        register(center.pauseCommand, actions.pause)
        register(center.togglePlayPauseCommand, actions.toggle)
        register(center.nextTrackCommand, actions.next)
        register(center.previousTrackCommand, actions.previous)
        #if os(iOS) || os(visionOS) || os(tvOS)
            let notifications = NotificationCenter.default
            if #available(iOS 27, tvOS 27, visionOS 27, *) {
                observers.append(
                    notifications.addObserver(
                        forName: AVAudioSession.didBecomeInactiveNotification, object: nil,
                        queue: .main
                    ) { _ in
                        MainActor.assumeIsolated { actions.pause() }
                    })
            } else {
                observers.append(
                    notifications.addObserver(
                        forName: AVAudioSession.interruptionNotification, object: nil,
                        queue: .main
                    ) { note in
                        let began =
                            (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                            == AVAudioSession.InterruptionType.began.rawValue
                        if began { MainActor.assumeIsolated { actions.pause() } }
                    })
            }
            observers.append(
                notifications.addObserver(
                    forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main
                ) { note in
                    let reason =
                        (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
                        == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
                    if reason { MainActor.assumeIsolated { actions.pause() } }
                })
        #endif
    }

    func update(script: SpeechScript?, index: Int, count: Int, isPlaying: Bool, rate: Double) {
        let center = MPNowPlayingInfoCenter.default()
        guard let script else {
            center.nowPlayingInfo = nil
            setCommands(enabled: false)
            #if os(macOS)
                center.playbackState = .stopped
            #endif
            return
        }
        setCommands(enabled: true)
        let count = max(count, 1)
        center.nowPlayingInfo = [
            MPMediaItemPropertyTitle: script.title,
            MPMediaItemPropertyArtist: script.author,
            MPNowPlayingInfoPropertyPlaybackProgress: Float(index) / Float(count),
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? rate : 0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyChapterNumber: index,
            MPNowPlayingInfoPropertyChapterCount: count,
        ]
        #if os(macOS)
            center.playbackState = isPlaying ? .playing : .paused
        #endif
    }

    private func setCommands(enabled: Bool) {
        for (command, _) in targets { command.isEnabled = enabled }
    }

    private func register(_ command: MPRemoteCommand, _ action: @escaping @MainActor () -> Void) {
        command.isEnabled = true
        let target = command.addTarget { _ in
            MainActor.assumeIsolated { action() }
            return .success
        }
        targets.append((command, target))
    }
}
