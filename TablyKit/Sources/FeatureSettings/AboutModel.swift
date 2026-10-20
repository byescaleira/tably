import Foundation
import Observation
import TablyDomain

@MainActor @Observable
final class AboutModel {
    let lottieURL = URL(string: "https://github.com/airbnb/lottie-ios")

    var shareMessage: String { String(appLocalized: "I'm using Tably. Take a look.") }
}
