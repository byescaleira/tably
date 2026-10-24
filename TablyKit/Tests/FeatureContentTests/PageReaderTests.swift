import CoreGraphics
import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureContent

@MainActor
struct PageReaderTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func loadedReader(comments: Int = 0) async throws -> (PageReader, ContentModel) {
        let stub = StubContent(result: .success(StubContent.post()))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories()
        ) { [now] in now }
        await content.load()
        let reader = PageReader(content: content)
        reader.size = CGSize(width: 1700, height: 300)
        reader.oneLine = 30
        reader.twoLines = 60
        reader.codeOneLine = 20
        reader.codeTwoLines = 40
        for item in content.readerItems { reader.heights[item] = 200 }
        return (reader, content)
    }

    @Test func waitsForEveryMeasureBeforePaging() async throws {
        let (reader, content) = try await loadedReader()
        #expect(!reader.pages.isEmpty)
        reader.heights[content.readerItems[0]] = nil
        #expect(reader.pages.isEmpty)
    }

    @Test func turnsForwardAndBackWithinTheSpreads() async throws {
        let (reader, _) = try await loadedReader()
        let spreads = reader.spreads
        #expect(spreads >= 1)
        #expect(reader.goBack() == .stay)
        for _ in 1..<spreads { #expect(reader.advance() == .turned) }
        #expect(reader.isLastSpread)
        #expect(reader.advance() != .turned)
        #expect(reader.goBack() == (spreads > 1 ? .turned : .stay))
    }

    @Test func columnsSplitTheWidthAroundTheGap() async throws {
        let (reader, _) = try await loadedReader()
        #expect(reader.columnWidth == (1700 - PageReader.gap) / 2)
        #expect(reader.lineHeight == 30)
    }
}
