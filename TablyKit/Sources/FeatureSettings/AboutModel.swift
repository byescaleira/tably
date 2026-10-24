import Foundation
import Observation
import TablyDomain

@MainActor @Observable
final class AboutModel {
    let lottieURL = URL(string: "https://github.com/airbnb/lottie-ios")
    let tabNewsURL = URL(string: "https://www.tabnews.com.br")
    let pocketURL = URL(string: "https://github.com/kyutai-labs/pocket-tts")
    let fluidAudioURL = URL(string: "https://github.com/FluidInference/FluidAudio")

    var shareMessage: String { String(appLocalized: "I'm using Tably. Take a look.") }
}
