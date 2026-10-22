import Foundation
import NaturalLanguage

public protocol ContentTranslator: Sendable {
    func translate(_ texts: [String]) async throws -> [String]
}

public enum TranslationTarget: Hashable, Sendable {
    case post
    case comment(String)
}

public enum TranslationState: Equatable, Sendable {
    case original, translating, translated, failed
}

public struct TranslationLanguages: Equatable, Sendable {
    public let source: Locale.Language
    public let target: Locale.Language
}

enum LanguageDetector {
    static let minimumConfidence = 0.6
    static let fallback = Locale.Language(identifier: "pt")
    static let sampleLength = 2000

    static func language(of text: String) -> Locale.Language? {
        guard text.contains(where: \.isLetter) else { return nil }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(sampleLength)))
        guard let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first
        else { return fallback }
        return confidence >= minimumConfidence
            ? Locale.Language(identifier: language.rawValue) : fallback
    }
}
