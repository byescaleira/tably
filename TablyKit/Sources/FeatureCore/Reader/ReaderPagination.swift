import Foundation

public struct ReaderSlice: Equatable, Sendable {
    public let item: Int
    public let offset: Double
    public let height: Double

    public init(item: Int, offset: Double, height: Double) {
        self.item = item
        self.offset = offset
        self.height = height
    }
}

public struct ReaderPage: Equatable, Sendable {
    public var items: [Int]
    public var slice: ReaderSlice?

    public init(items: [Int], slice: ReaderSlice? = nil) {
        self.items = items
        self.slice = slice
    }
}

public enum ReaderPagination {
    public static let minimumSliceLines = 3.0

    public static func pages(
        heights: [Double], pageHeight: Double, spacing: Double, lineHeight: Double,
        lineHeights: [Int: Double] = [:], keepsWithNext: Set<Int> = []
    ) -> [ReaderPage] {
        guard pageHeight > 0 else { return [] }
        var pages: [ReaderPage] = []
        var current: [Int] = []
        var used = 0.0
        func flush(_ slice: ReaderSlice? = nil) {
            guard !current.isEmpty || slice != nil else { return }
            pages.append(ReaderPage(items: current, slice: slice))
            current = []
            used = 0
        }
        for (index, height) in heights.enumerated() {
            let needed = current.isEmpty ? height : used + spacing + height
            if needed <= pageHeight, keepsWithNext.contains(index), !current.isEmpty,
                heights.indices.contains(index + 1),
                !canStart(
                    heights[index + 1], room: pageHeight - needed - spacing,
                    pageHeight: pageHeight, lineHeight: lineHeights[index + 1] ?? lineHeight)
            {
                flush()
                current = [index]
                used = height
                continue
            }
            if needed <= pageHeight {
                current.append(index)
                used = needed
                continue
            }
            guard height > pageHeight else {
                flush()
                current = [index]
                used = height
                continue
            }
            let line = lineHeights[index] ?? lineHeight
            var offset = 0.0
            if !current.isEmpty {
                let room = lines(pageHeight - used - spacing, line)
                if room >= line * minimumSliceLines {
                    flush(ReaderSlice(item: index, offset: 0, height: room))
                    offset = room
                } else {
                    flush()
                }
            }
            let step = sliceStep(pageHeight, line)
            while offset < height {
                flush(ReaderSlice(item: index, offset: offset, height: step))
                offset += step
            }
        }
        flush()
        return pages
    }

    public static func sliceStep(_ pageHeight: Double, _ lineHeight: Double) -> Double {
        guard lineHeight > 0, lineHeight < pageHeight else { return pageHeight }
        return lines(pageHeight, lineHeight)
    }

    public static func spreadCount(pages: Int) -> Int {
        (pages + 1) / 2
    }

    public static func progress(spread: Int, spreads: Int) -> Double {
        spreads > 1 ? Double(spread) / Double(spreads - 1) : 1
    }

    public static func spread(for progress: Double, spreads: Int) -> Int {
        guard spreads > 1 else { return 0 }
        let clamped = min(max(progress, 0), 1)
        return Int((clamped * Double(spreads - 1)).rounded())
    }

    private static func canStart(
        _ height: Double, room: Double, pageHeight: Double, lineHeight: Double
    ) -> Bool {
        if height <= room { return true }
        return height > pageHeight && lines(room, lineHeight) >= lineHeight * minimumSliceLines
    }

    private static func lines(_ height: Double, _ lineHeight: Double) -> Double {
        guard lineHeight > 0 else { return height }
        return (height / lineHeight).rounded(.down) * lineHeight
    }
}
