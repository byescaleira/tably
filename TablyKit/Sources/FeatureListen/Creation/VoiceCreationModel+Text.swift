import FeatureCore
import Foundation
import TablyDomain

#if !os(tvOS)
    extension VoiceCreationModel {
        public var title: String {
            switch step {
            case .source: String(appLocalized: "Create Your Voice")
            case .recording: String(appLocalized: "Read This Out Loud")
            case .excerpt: String(appLocalized: "Pick the Best Part")
            case .consent: String(appLocalized: "Is This Voice Yours?")
            case .name: String(appLocalized: "Name Your Voice")
            case .done: String(appLocalized: "Your Voice Is Ready")
            }
        }

        public var message: String {
            switch step {
            case .source:
                String(
                    appLocalized:
                        "Record or pick 5 to 10 seconds of one person speaking clearly, with no music. It never leaves your devices."
                )
            case .recording:
                String(
                    appLocalized:
                        "Hi! I'm recording my voice so Tably can read TabNews to me. Today I want the latest on technology, programming and startups, told with calm and clear energy."
                )
            case .excerpt:
                String(
                    appLocalized:
                        "Tably picked the clearest 10 seconds. Drag the highlight to use another part."
                )
            case .consent:
                String(
                    appLocalized:
                        "Only use your own voice, or the voice of someone who agreed to it. Tably keeps it private on your devices."
                )
            case .name:
                namingMessage
            case .done:
                String(appLocalized: "Choose it in Voices to hear posts and comments with it.")
            }
        }

        public var nameTitle: String { String(appLocalized: "Name") }

        public var okTitle: String { String(appLocalized: "OK") }

        public var failureTitle: String { String(appLocalized: "Couldn't Create the Voice") }

        public var consentTitle: String {
            String(appLocalized: "This is my voice, or I have permission to use it")
        }

        public var playTitle: String {
            isPlaying ? String(appLocalized: "Stop Preview") : String(appLocalized: "Play Preview")
        }

        public var playSymbol: String { isPlaying ? "stop.fill" : "play.fill" }

        public var elapsedText: String {
            let format = Duration.TimeFormatStyle(pattern: .minuteSecond).locale(.app)
            let now = Duration.seconds(Int(elapsed)).formatted(format)
            let limit = Duration.seconds(Int(Self.longestRecording)).formatted(format)
            return "\(now) / \(limit)"
        }

        public var excerptText: String {
            let seconds = Double(window.count) / Double(VoiceSample.rate)
            let length = Duration.seconds(Int(seconds.rounded())).formatted(
                .units(allowed: [.seconds], width: .wide).locale(.app))
            return String(appLocalized: "\(length) selected")
        }

        public var creatingText: String { String(appLocalized: "Creating your voice…") }

        public func issueText(_ issue: VoiceSample.Issue) -> String {
            switch issue {
            case .tooQuiet: String(appLocalized: "Too quiet. Get closer to the microphone.")
            case .clipped: String(appLocalized: "Too loud. Move a little away from the microphone.")
            case .tooMuchSilence:
                String(appLocalized: "Too many pauses. Pick a part with more speech.")
            }
        }

        var namingMessage: String {
            let languages = library.readyLanguages.compactMap {
                Locale.app.localizedString(forIdentifier: $0.rawValue)
            }
            let list = languages.formatted(.list(type: .and).locale(.app))
            return String(
                appLocalized:
                    "Tably makes it for \(list). The first voice downloads about 28 MB for each language."
            )
        }

        var tooShortMessage: String {
            String(appLocalized: "This audio is too short. Use at least 5 seconds of speech.")
        }

        var microphoneFailure: String {
            String(appLocalized: "Allow the microphone for Tably in Settings to record your voice.")
        }

        var importFailure: String {
            String(appLocalized: "This file has no audio Tably can use. Try another one.")
        }

        var creationFailure: String {
            String(appLocalized: "Check your connection and try again.")
        }
    }
#endif
