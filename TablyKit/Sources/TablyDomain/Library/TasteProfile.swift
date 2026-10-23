import Foundation
import NaturalLanguage

public struct TasteProfile: Sendable {
    public enum Reason: Hashable, Sendable {
        case author(String)
        case topic(String)
    }

    public static let likeWeight = 3.0
    public static let finishedWeight = 2.0
    public static let openWeight = 1.0
    public static let upWeight = 2.0
    public static let downWeight = -2.0
    public static let halfLife: TimeInterval = 30 * 86_400
    public static let minimumSignals = 5
    public static let shownCount = 5
    public static let resetKey = "tably.taste.resetAt"
    public static let stopWords: Set<String> = [
        "como", "por", "que", "para", "porque", "qual", "quais", "quando", "onde", "meu", "minha",
        "meus", "minhas", "seu", "sua", "uma", "uns", "umas", "isso", "este", "esta", "esse",
        "essa", "ainda", "sobre", "mais", "menos", "muito", "pouco", "sem", "com", "dos", "das",
        "the", "how", "why", "what", "when", "where", "who", "which", "this", "that", "my", "your",
        "our", "and", "for", "with", "about", "from", "into", "you", "are", "is", "not",
    ]

    public private(set) var authors: [String: Double] = [:]
    public private(set) var topics: [String: Double] = [:]
    public private(set) var signals = 0

    public init(
        likes: [LikeRecord], reads: [ReadingRecord], votes: [VoteRecord], now: Date,
        since resetAt: Date? = nil
    ) {
        let start = resetAt ?? .distantPast
        for like in likes where like.likedAt > start {
            add(like.publication, weight: Self.likeWeight, at: like.likedAt, now: now)
        }
        for read in reads where read.openedAt > start {
            let weight =
                read.progress >= ReadingProgress.finished ? Self.finishedWeight : Self.openWeight
            add(read.publication, weight: weight, at: read.openedAt, now: now)
        }
        for vote in votes where vote.votedAt > start {
            let weight = vote.direction == .up ? Self.upWeight : Self.downWeight
            add(vote.publication, weight: weight, at: vote.votedAt, now: now)
        }
    }

    public var isReady: Bool { signals >= Self.minimumSignals }

    public func score(_ publication: Publication) -> (value: Double, reason: Reason?) {
        let author = publication.reference.username.lowercased()
        let authorScore = authors[author] ?? 0
        let best = Self.terms(in: publication.title ?? "")
            .map { ($0, topics[$0] ?? 0) }
            .max { $0.1 < $1.1 }
        let topicScore = best?.1 ?? 0
        let value = authorScore + topicScore
        guard value > 0 else { return (value, nil) }
        if authorScore >= topicScore {
            return (value, .author(publication.reference.username))
        }
        return (value, best.map { .topic($0.0) })
    }

    public func ranked(_ publications: [Publication], excluding known: Set<String>) -> [(
        Publication, Reason
    )] {
        publications
            .filter { !known.contains($0.reference.key) }
            .compactMap { publication -> (Publication, Reason, Double)? in
                let scored = score(publication)
                guard let reason = scored.reason, scored.value > 0 else { return nil }
                return (publication, reason, scored.value)
            }
            .sorted { $0.2 > $1.2 }
            .prefix(Self.shownCount)
            .map { ($0.0, $0.1) }
    }

    public static func terms(in title: String) -> [String] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = title
        var terms: [String] = []
        tagger.enumerateTags(
            in: title.startIndex..<title.endIndex, unit: .word, scheme: .lexicalClass,
            options: [.omitWhitespace, .omitPunctuation]
        ) { tag, range in
            let original = String(title[range])
            let word = original.lowercased()
            let isName = original.first?.isUppercase == true
            if tag == .noun || isName, word.count >= 3, !stopWords.contains(word),
                !terms.contains(word)
            {
                terms.append(word)
            }
            return true
        }
        return terms
    }

    private mutating func add(
        _ publication: Publication, weight: Double, at date: Date, now: Date
    ) {
        let age = max(now.timeIntervalSince(date), 0)
        let decayed = weight * pow(0.5, age / Self.halfLife)
        signals += 1
        authors[publication.reference.username.lowercased(), default: 0] += decayed
        for term in Self.terms(in: publication.title ?? "") {
            topics[term, default: 0] += decayed / 2
        }
    }
}
