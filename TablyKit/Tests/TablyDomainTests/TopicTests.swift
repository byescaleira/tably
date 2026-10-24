import Foundation
import Testing

@testable import TablyDomain

struct TopicTests {
    @Test func titlesKeepNamesAndAcronymsAndDropCommonWords() {
        let keys = Set(
            TopicExtractor.terms(in: "Como criei uma API com IA para o Linux").map(\.key))
        #expect(keys.contains("api"))
        #expect(keys.contains("ia"))
        #expect(keys.contains("linux"))
        #expect(keys.isDisjoint(with: ["como", "criei", "uma", "com", "para", "o"]))
    }

    @Test func knownPhrasesStayTogetherAndGerundsLeave() {
        let keys = Set(
            TopicExtractor.terms(in: "Construindo um projeto Open Source com Claude Code")
                .map(\.key))
        #expect(keys.contains("opensource"))
        #expect(keys.contains("claudecode"))
        #expect(!keys.contains("open"))
        #expect(!keys.contains("construindo"))
    }

    @Test func phrasesMatchOnlyWholeWords() {
        let keys = Set(TopicExtractor.terms(in: "Devs code review e backends").map(\.key))
        #expect(!keys.contains("vscode"))
        #expect(!keys.contains("backend"))
    }

    @Test func keysIgnoreCaseAndAccents() {
        #expect(TopicExtractor.key(of: "Segurança") == TopicExtractor.key(of: "seguranca"))
        #expect(TopicExtractor.key(of: "IA") == "ia")
    }

    @Test func weightGrowsSlowlyWithTabcoinsAndComments() {
        let quiet = TopicRanking.weight(tabcoins: 0, comments: 0)
        let liked = TopicRanking.weight(tabcoins: 20, comments: 5)
        let huge = TopicRanking.weight(tabcoins: 400, comments: 5)
        #expect(quiet == 1)
        #expect(liked > quiet)
        #expect(huge < liked * 2)
        #expect(TopicRanking.weight(tabcoins: -5, comments: 0) == 1)
    }

    @Test func topicsNeedTwoItemsAndSortByRelevance() {
        let documents = [
            TopicDocument(id: "1", text: "swift linux", weight: 3),
            TopicDocument(id: "2", text: "swift rust", weight: 1),
            TopicDocument(id: "3", text: "linux swift swift", weight: 1),
        ]
        let result = TopicRanking.rank(documents, terms: Self.words)
        #expect(result.topics.map(\.key) == ["swift", "linux"])
        #expect(result.topics.first?.relevance == 5)
        #expect(result.topics.first?.count == 3)
        #expect(result.matches["linux"] == ["1", "3"])
        #expect(result.matches["rust"] == nil)
    }

    @Test func pluralsJoinTheirSingularAndTheCommonFormIsShown() {
        let documents = [
            TopicDocument(id: "1", text: "Containers", weight: 1),
            TopicDocument(id: "2", text: "container", weight: 1),
            TopicDocument(id: "3", text: "container", weight: 1),
        ]
        let result = TopicRanking.rank(documents, terms: Self.words)
        #expect(result.topics.map(\.key) == ["container"])
        #expect(result.topics.first?.title == "container")
        #expect(result.topics.first?.count == 3)
    }

    @Test func atMostFortyTopics() {
        let documents = (0..<2).map { index in
            TopicDocument(
                id: "\(index)", text: (0..<60).map { "term\($0)" }.joined(separator: " "),
                weight: 1)
        }
        #expect(TopicRanking.rank(documents, terms: Self.words).topics.count == TopicRanking.limit)
    }

    @Test func sizeGrowsFasterAtTheTop() {
        let topics = [
            Topic(key: "a", title: "a", relevance: 10, count: 2),
            Topic(key: "b", title: "b", relevance: 1.5625, count: 2),
            Topic(key: "c", title: "c", relevance: 1, count: 2),
        ]
        #expect(TopicRanking.scale(of: topics[0], in: topics, range: 1...2) == 2)
        #expect(abs(TopicRanking.scale(of: topics[1], in: topics, range: 1...2) - 1.125) < 0.0001)
        #expect(TopicRanking.scale(of: topics[2], in: topics, range: 1...2) == 1)
    }

    private static func words(_ text: String) -> [TopicExtractor.Term] {
        text.split(separator: " ").map {
            TopicExtractor.Term(key: TopicExtractor.key(of: String($0)), form: String($0))
        }
    }
}
