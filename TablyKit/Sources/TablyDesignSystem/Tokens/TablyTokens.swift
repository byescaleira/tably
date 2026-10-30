import SwiftUI

extension Color {
    public static let tablySky = Color(light: 0x2477B8, dark: 0x5AB0EA)
}

extension Font {
    public static let sectionAction = Font.subheadline.weight(.semibold)
}

extension CGFloat {
    public static let playControl: CGFloat = 72
    public static let chartHeight: CGFloat = 180
    public static let editorHeight: CGFloat = 220
    public static let editorMaxHeight: CGFloat = 480
    public static let topicBase: CGFloat = 17
    public static let paywallColumn: CGFloat = 72
    public static let iconChoice: CGFloat = 60
    public static let emptyAnimationWidth: CGFloat = 260
    public static let listColumn: CGFloat = 380
    #if os(tvOS)
        public static let groupedColumn: CGFloat = 560
    #else
        public static let groupedColumn: CGFloat = 320
    #endif
}
