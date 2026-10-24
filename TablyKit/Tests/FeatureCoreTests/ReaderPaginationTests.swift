import Testing

@testable import FeatureCore

struct ReaderPaginationTests {
    private func pages(_ heights: [Double], page: Double, line: Double = 30) -> [ReaderPage] {
        ReaderPagination.pages(heights: heights, pageHeight: page, spacing: 20, lineHeight: line)
    }

    @Test func blocksFillAPageAndBreakToTheNext() {
        let result = pages([300, 300, 300], page: 700)
        #expect(result.map(\.items) == [[0, 1], [2]])
        #expect(result.allSatisfy { $0.slice == nil })
    }

    @Test func spacingCountsBetweenBlocksOnly() {
        #expect(pages([340, 340], page: 700).map(\.items) == [[0, 1]])
    }

    @Test func aLongBlockStartsInTheRoomLeftAndContinuesOnWholeLines() {
        let result = pages([100, 2000, 100], page: 800)
        #expect(result.first?.items == [0])
        #expect(result.first?.slice == ReaderSlice(item: 1, offset: 0, height: 660))
        #expect(result.dropFirst().prefix(2).map(\.slice?.offset) == [660, 1440])
        #expect(
            result.dropFirst().prefix(2).allSatisfy { $0.items.isEmpty && $0.slice?.height == 780 })
        #expect(result.last?.items == [2])
    }

    @Test func littleRoomLeftSendsTheLongBlockToTheNextPage() {
        let result = pages([700, 2000], page: 800)
        #expect(result.first == ReaderPage(items: [0]))
        #expect(result[1].slice == ReaderSlice(item: 1, offset: 0, height: 780))
    }

    @Test func aHeadingMovesToTheNextPageWithItsText() {
        let result = ReaderPagination.pages(
            heights: [600, 60, 300], pageHeight: 800, spacing: 20, lineHeight: 30,
            keepsWithNext: [1])
        #expect(result.map(\.items) == [[0], [1, 2]])
        let fits = ReaderPagination.pages(
            heights: [400, 60, 200], pageHeight: 800, spacing: 20, lineHeight: 30,
            keepsWithNext: [1])
        #expect(fits.map(\.items) == [[0, 1, 2]])
    }

    @Test func codeSlicesFollowTheirOwnLineHeight() {
        let result = ReaderPagination.pages(
            heights: [2000], pageHeight: 800, spacing: 20, lineHeight: 30, lineHeights: [0: 22])
        #expect(result.first?.slice?.height == 792)
    }

    @Test func theSliceStepNeverExceedsThePage() {
        #expect(ReaderPagination.sliceStep(800, 30) == 780)
        #expect(ReaderPagination.sliceStep(800, 0) == 800)
        #expect(ReaderPagination.sliceStep(800, 900) == 800)
    }

    @Test func noRoomMeansNoPages() {
        #expect(pages([100], page: 0).isEmpty)
    }

    @Test func spreadsPairPagesAndMapToProgress() {
        #expect(ReaderPagination.spreadCount(pages: 5) == 3)
        #expect(ReaderPagination.spreadCount(pages: 4) == 2)
        #expect(ReaderPagination.progress(spread: 1, spreads: 3) == 0.5)
        #expect(ReaderPagination.progress(spread: 0, spreads: 1) == 1)
        #expect(ReaderPagination.spread(for: 0.5, spreads: 3) == 1)
        #expect(ReaderPagination.spread(for: 2, spreads: 3) == 2)
        #expect(ReaderPagination.spread(for: 0.9, spreads: 1) == 0)
    }
}
