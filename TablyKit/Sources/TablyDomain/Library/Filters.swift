import Foundation
import Synchronization

public enum FilterPlace: String, CaseIterable, Identifiable, Sendable, Codable {
    case feed, home, trending, sources

    public var id: String { rawValue }
}

public struct MutedTerm: Hashable, Sendable, Codable, Identifiable {
    public var term: String
    public var addedAt: Date

    public init(term: String, addedAt: Date) {
        self.term = term.trimmingCharacters(in: .whitespacesAndNewlines)
        self.addedAt = addedAt
    }

    public var key: String { TextFilter.key(term) }
    public var id: String { key }
}

public protocol FilterStore: Sendable {
    func muted() async -> [MutedTerm]
    func saveMuted(_ term: MutedTerm) async
    func removeMuted(_ key: String) async
}

public enum TextFilter {
    public static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func matches(_ text: String, keys: Set<String>) -> Bool {
        guard !keys.isEmpty else { return false }
        let folded = " " + key(text).map { $0.isLetter || $0.isNumber ? $0 : " " } + " "
        return keys.contains { term in
            let words = term.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            guard !words.isEmpty else { return false }
            return folded.contains(" " + words.joined(separator: " ") + " ")
        }
    }
}

public final class MemoryFilterStore: FilterStore {
    private let state = Mutex([String: MutedTerm]())

    public init(_ terms: [MutedTerm] = []) {
        state.withLock { stored in
            for term in terms { stored[term.key] = term }
        }
    }

    public func muted() async -> [MutedTerm] {
        state.withLock { $0.values.sorted { $0.addedAt > $1.addedAt } }
    }

    public func saveMuted(_ term: MutedTerm) async {
        state.withLock { $0[term.key] = term }
    }

    public func removeMuted(_ key: String) async {
        state.withLock { $0[key] = nil }
    }
}
