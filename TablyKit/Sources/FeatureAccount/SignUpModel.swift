import FeatureCore
import Foundation
import Observation

@MainActor @Observable
public final class SignUpModel {
    public static let signUpURL = URL(string: "https://www.tabnews.com.br/cadastro")

    public init() {}

    public var signUpURL: URL? { Self.signUpURL }

    public var canOpenSignUp: Bool { signUpURL != nil }

    public var termsURL: URL? { ParticipationTerms.termsURL }
}
