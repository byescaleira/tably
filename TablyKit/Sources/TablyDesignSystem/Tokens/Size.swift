import SwiftUI

extension CGFloat {
    public static let badgeS: CGFloat = 28
    public static let badgeM: CGFloat = 36
    public static let badgeL: CGFloat = 44
    public static let badgeXL: CGFloat = 56
    public static let ring: CGFloat = 76
    public static let playControl: CGFloat = 72
    public static let medallion: CGFloat = 112
    public static let barHeight: CGFloat = 10
    public static let chartHeight: CGFloat = 180
    public static let editorHeight: CGFloat = 220
    public static let editorMaxHeight: CGFloat = 480
    public static let rowHeight: CGFloat = 44
    public static let topicBase: CGFloat = 17
    public static let paywallColumn: CGFloat = 72
    public static let iconChoice: CGFloat = 60
    public static let emptyAnimationWidth: CGFloat = 260
    #if os(tvOS)
        public static let readableColumn: CGFloat = 1100
        public static let groupedColumn: CGFloat = 560
    #else
        public static let readableColumn: CGFloat = 560
        public static let groupedColumn: CGFloat = 320
    #endif
    public static let inspectorMin: CGFloat = 320
    public static let inspectorIdeal: CGFloat = 400
    public static let listColumn: CGFloat = 380
    public static let inspectorMax: CGFloat = 480
}
