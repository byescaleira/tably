import Foundation

public enum TopicRanking {
    public static let limit = 40
    public static let minimumItems = 2

    public struct Result: Sendable {
        public var topics: [Topic]
        public var matches: [String: [String]]
    }

    public static func weight(tabcoins: Int, comments: Int) -> Double {
        1 + log(1 + Double(max(tabcoins, 0))) + 0.5 * log(1 + Double(max(comments, 0)))
    }

    public static func rank(
        _ documents: [TopicDocument],
        terms: ((String) -> [TopicExtractor.Term])? = nil
    ) -> Result {
        let terms = terms ?? TopicExtractor.extractor()
        var relevance: [String: Double] = [:]
        var matches: [String: [String]] = [:]
        var forms: [String: [String: Int]] = [:]
        for document in documents {
            var seen: Set<String> = []
            for term in terms(document.text) {
                forms[term.key, default: [:]][term.form, default: 0] += 1
                guard seen.insert(term.key).inserted else { continue }
                relevance[term.key, default: 0] += document.weight
                matches[term.key, default: []].append(document.id)
            }
        }
        mergePlurals(&relevance, &matches, &forms)
        let topics = relevance.compactMap { key, value -> Topic? in
            let count = matches[key]?.count ?? 0
            guard count >= minimumItems else { return nil }
            return Topic(
                key: key, title: title(forms[key] ?? [:], key: key), relevance: value, count: count)
        }
        .sorted { $0.relevance == $1.relevance ? $0.key < $1.key : $0.relevance > $1.relevance }
        let shown = Array(topics.prefix(limit))
        let keys = Set(shown.map(\.key))
        return Result(topics: shown, matches: matches.filter { keys.contains($0.key) })
    }

    public static func scale(of topic: Topic, in topics: [Topic], range: ClosedRange<Double>)
        -> Double
    {
        guard let top = topics.map(\.relevance).max(), let bottom = topics.map(\.relevance).min(),
            top > bottom
        else { return range.lowerBound }
        let share = pow((topic.relevance - bottom) / (top - bottom), 0.75)
        return range.lowerBound + share * (range.upperBound - range.lowerBound)
    }

    private static func mergePlurals(
        _ relevance: inout [String: Double], _ matches: inout [String: [String]],
        _ forms: inout [String: [String: Int]]
    ) {
        for key in relevance.keys.sorted() where key.hasSuffix("s") && key.count > 4 {
            let singular = String(key.dropLast())
            guard relevance[singular] != nil, let ids = matches[key] else { continue }
            let known = Set(matches[singular] ?? [])
            let added = ids.filter { !known.contains($0) }
            relevance[singular, default: 0] +=
                (relevance[key] ?? 0)
                * Double(added.count) / Double(max(ids.count, 1))
            matches[singular, default: []] += added
            forms[singular, default: [:]].merge(forms[key] ?? [:], uniquingKeysWith: +)
            relevance[key] = nil
            matches[key] = nil
            forms[key] = nil
        }
    }

    private static func title(_ forms: [String: Int], key: String) -> String {
        forms.max { $0.value == $1.value ? $0.key > $1.key : $0.value < $1.value }?.key ?? key
    }
}
