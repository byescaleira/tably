import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

@MainActor
struct ContentPagesTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func model(_ stub: StubContent) throws -> ContentModel {
        ContentModel(reference: StubContent.reference, repositories: try stub.repositories()) {
            [now] in now
        }
    }

    @Test func theReaderStartsWithTheHeaderThenEachBlock() async throws {
        let content = try model(StubContent(result: .success(StubContent.post())))
        #expect(content.readerItems == [.header])
        await content.load()
        let blocks = content.displayedDocument?.blocks.count ?? 0
        #expect(blocks > 0)
        #expect(content.readerItems.first == .header)
        #expect(content.readerHeadings.contains(1))
        #expect(
            content.readerItems.dropFirst().prefix(blocks)
                == ArraySlice((0..<blocks).map(ReaderItem.block)))
    }

    @Test func theIndicatorNamesTheSpreadAndTheHintTheNextStep() async throws {
        let content = try model(StubContent(result: .success(StubContent.post())))
        await content.load()
        #expect(
            content.pageIndicator(spread: 0, pageCount: 3) == String(appLocalized: "Pages 1–2 of 3")
        )
        #expect(
            content.pageIndicator(spread: 1, pageCount: 3) == String(appLocalized: "Page 3 of 3"))
        #expect(content.pageHint(isLastSpread: false) != content.pageHint(isLastSpread: true))
    }
}
