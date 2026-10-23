import Foundation
import NaturalLanguage
import TablyDomain
import TablyMarkdown

public struct SpeechLine: Identifiable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case title, byline, heading, text, notice
    }

    public let id: Int
    public let text: String
    public let language: VoiceLanguage
    public let kind: Kind
}

public struct SpeechScript: Identifiable, Hashable, Sendable {
    public let reference: PublicationReference
    public let title: String
    public let author: String
    public let lines: [SpeechLine]

    public var id: String { reference.key }

    public var languages: Set<VoiceLanguage> { Set(lines.map(\.language)) }

    public init(
        reference: PublicationReference, title: String, author: String,
        document: MarkdownDocument?
    ) {
        self.reference = reference
        self.title = title
        self.author = author
        let fallback =
            Self.language(of: [title, document?.plainText ?? ""].joined(separator: " "))
            ?? .portuguese
        var builder = Builder(fallback: fallback)
        builder.add(title, kind: .title, language: fallback)
        builder.add(Self.byline(author, in: fallback), kind: .byline, language: fallback)
        for block in document?.blocks ?? [] {
            builder.add(block)
        }
        lines = builder.lines
    }

    static func byline(_ author: String, in language: VoiceLanguage) -> String {
        switch language {
        case .portuguese: "Por \(author)."
        case .english: "By \(author)."
        }
    }

    static func notice(_ skipped: Skipped, in language: VoiceLanguage) -> String {
        switch (skipped, language) {
        case (.code, .portuguese): "Bloco de código pulado."
        case (.code, .english): "Code block skipped."
        case (.table, .portuguese): "Tabela pulada."
        case (.table, .english): "Table skipped."
        case (.math, .portuguese): "Fórmula pulada."
        case (.math, .english): "Formula skipped."
        }
    }

    static func language(of text: String) -> VoiceLanguage? {
        guard text.count(where: \.isLetter) >= 20 else { return nil }
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.portuguese, .english]
        recognizer.processString(String(text.prefix(2000)))
        switch recognizer.dominantLanguage {
        case .portuguese: return .portuguese
        case .english: return .english
        default: return nil
        }
    }

    enum Skipped {
        case code, table, math
    }

    private struct Builder {
        let fallback: VoiceLanguage
        var lines: [SpeechLine] = []

        mutating func add(_ text: String, kind: SpeechLine.Kind, language: VoiceLanguage) {
            let clean = text.split(whereSeparator: \.isNewline).joined(separator: " ")
                .trimmingCharacters(in: .whitespaces)
            guard clean.contains(where: { $0.isLetter || $0.isNumber }) else { return }
            lines.append(SpeechLine(id: lines.count, text: clean, language: language, kind: kind))
        }

        mutating func add(_ block: MarkdownBlock) {
            switch block {
            case .heading(_, let content):
                speak(content.map(\.plainText).joined(), kind: .heading)
            case .paragraph(let content):
                speak(content.map(\.plainText).joined(), kind: .text)
            case .quote(let blocks), .details(_, let blocks):
                for child in blocks { add(child) }
            case .list(let list):
                for item in list.items {
                    for child in item.blocks { add(child) }
                }
            case .code:
                skip(.code)
            case .table:
                skip(.table)
            case .math:
                skip(.math)
            case .rule, .html:
                break
            }
        }

        private mutating func speak(_ text: String, kind: SpeechLine.Kind) {
            let language = SpeechScript.language(of: text) ?? fallback
            let tokenizer = NLTokenizer(unit: .sentence)
            tokenizer.string = text
            tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
                add(String(text[range]), kind: kind, language: language)
                return true
            }
        }

        private mutating func skip(_ skipped: Skipped) {
            let language = lines.last?.language ?? fallback
            add(SpeechScript.notice(skipped, in: language), kind: .notice, language: language)
        }
    }
}
