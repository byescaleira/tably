import Foundation
import NaturalLanguage

public enum TopicExtractor {
    public struct Term: Hashable, Sendable {
        public var key: String
        public var form: String
    }

    public static func extractor() -> (String) -> [Term] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        return { terms(in: $0, tagger: tagger) }
    }

    public static func terms(in text: String) -> [Term] {
        extractor()(text)
    }

    static func terms(in text: String, tagger: NLTagger) -> [Term] {
        var text = text
        var terms: [Term] = []
        for phrase in phrases {
            while let range = wholeWord(phrase, in: text) {
                terms.append(
                    Term(key: key(of: phrase).filter(\.isLetter), form: String(text[range])))
                text.replaceSubrange(range, with: " · ")
            }
        }
        tagger.string = text
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .joinNames]
        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass,
            options: options
        ) { tag, range in
            let form = String(text[range]).trimmingCharacters(in: .punctuationCharacters)
            let name = tagger.tag(at: range.lowerBound, unit: .word, scheme: .nameType).0
            if let term = term(form, lexicalClass: tag, name: name) { terms.append(term) }
            return true
        }
        return terms
    }

    static func term(_ form: String, lexicalClass: NLTag?, name: NLTag?) -> Term? {
        let key = key(of: form)
        guard key.count > 1, key.contains(where: \.isLetter), !stopwords.contains(key) else {
            return nil
        }
        let isName = [.personalName, .placeName, .organizationName].contains(name)
        let isAcronym = form.count <= 6 && form == form.uppercased() && form != form.lowercased()
        guard isName || isAcronym || kept.contains(lexicalClass) else { return nil }
        guard key.count > 2 || isAcronym else { return nil }
        guard isName || isAcronym || !Self.isVerbForm(key) else { return nil }
        return Term(key: key, form: form)
    }

    static func wholeWord(_ phrase: String, in text: String) -> Range<String.Index>? {
        var start = text.startIndex
        while let range = text.range(
            of: phrase, options: [.caseInsensitive, .diacriticInsensitive],
            range: start..<text.endIndex)
        {
            let before =
                range.lowerBound == text.startIndex
                ? nil : text[text.index(before: range.lowerBound)]
            let after = range.upperBound == text.endIndex ? nil : text[range.upperBound]
            if !(before?.isLetter ?? false), !(after?.isLetter ?? false) { return range }
            start = range.upperBound
        }
        return nil
    }

    public static func key(of form: String) -> String {
        form.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static let kept: Set<NLTag?> = [.noun, .otherWord, nil]

    static func isVerbForm(_ key: String) -> Bool {
        ["ando", "endo", "indo", "amos", "emos", "imos", "aram", "eram", "iram"]
            .contains { key.count > $0.count + 2 && key.hasSuffix($0) }
    }

    static let phrases = [
        "open source", "open-source", "opensource", "machine learning", "software livre",
        "front-end", "frontend", "back-end",
        "backend", "full stack", "fullstack", "claude code", "vs code", "visual studio",
        "github copilot", "hacker news", "google cloud", "home office", "inteligência artificial",
        "artificial intelligence", "banco de dados", "linha de comando",
    ]

    static let stopwords: Set<String> = [
        "a", "ao", "aos", "as", "ate", "com", "como", "da", "das", "de", "do", "dos", "e", "ela",
        "ele", "em", "entre", "era", "essa", "esse", "esta", "este", "eu", "foi", "for", "ha",
        "isso", "isto", "ja", "la", "lhe", "mais", "mas", "me", "mesmo", "meu", "minha", "muito",
        "na", "nao", "nas", "nem", "no", "nos", "nossa", "nosso", "num", "numa", "o", "os", "ou",
        "para", "pela", "pelo", "por", "porque", "pra", "pro", "quando", "que", "quem", "se",
        "sem", "ser", "seu", "sua", "so", "sobre", "tambem", "tem", "ter", "um", "uma", "voce",
        "vai", "vou", "fazer", "feito", "fiz", "criei", "criar", "usar", "usando", "pode", "posso",
        "precisa", "dia", "dias", "ano", "anos", "vez", "coisa", "coisas", "forma", "parte",
        "pessoa", "pessoas", "gente", "aqui", "agora", "hoje", "ainda", "depois", "antes", "bem",
        "the", "and", "with", "from", "this", "that", "your", "you", "are", "was", "how",
        "what", "why", "when", "into", "about", "its", "our", "out", "new", "use", "using", "get",
        "make", "can", "will", "just", "more", "part", "way", "day", "week", "year", "time",
        "thing", "things", "people", "tabnews", "pitch", "duvida", "ajuda", "meus", "minhas",
        "seus", "suas", "primeiro", "primeira", "cada", "todo", "toda", "todos", "todas",
        "sozinho", "sozinha", "aprendi", "lanca", "roda", "milhoes", "mil", "novo", "nova",
        "novos", "novas", "melhor", "melhores", "grande", "algo", "tudo", "nada", "outro",
        "outra", "outros", "menos", "muita", "muitos", "pouco", "ideia", "dica", "dicas",
        "guia", "real", "mes", "meses", "semana", "sera", "seria", "deve",
        "pq", "vale", "quer", "quero", "sei", "acho", "estou", "estao", "sao", "tenho",
        "fica", "ficou", "virou", "chegou", "existe", "precisei", "consegui", "resolvi",
        "comecei", "decidi", "atualiza", "linha", "onde", "verdade", "uso", "padrao", "first",
        "every", "own", "best",
        "big", "via", "vs",
    ]
}
