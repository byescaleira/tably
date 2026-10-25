import SwiftUI
import TablyDesignSystem
import Testing

struct TokenTests {
    @Test func spacingGrowsStepByStep() {
        let scale: [CGFloat] = [
            .spaceHairline, .space2XS, .spaceXS, .spaceS, .spaceM, .spaceL, .spaceInset, .spaceXL,
            .space2XL,
        ]
        #expect(scale == scale.sorted())
        #expect(Set(scale).count == scale.count)
    }

    @Test func radiiAndOpacitiesKeepTheirOrder() {
        #expect([CGFloat.radiusS, .radiusM, .radiusL, .radiusGroup].isSorted)
        #expect(
            [Double.opacityHidden, .opacityFill, .opacityTint, .opacitySoft, .opacityStrong]
                .isSorted)
    }

    @Test func invalidHexFallsBackToTheAccentColor() {
        #expect(Color(hex: "not a color") == .accentColor)
        #expect(Color(hex: nil) == .accentColor)
        #expect(Color(hex: "#2477B8") != .accentColor)
    }
}

extension Array where Element: Comparable {
    fileprivate var isSorted: Bool { self == sorted() }
}

struct ProminentContrastTests {
    private func luminance(_ hex: UInt32) -> Double {
        func linear(_ value: UInt32) -> Float {
            let channel = Float(value) / 255
            return channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return ProminentContrast.luminance(
            red: linear(hex >> 16 & 0xFF), green: linear(hex >> 8 & 0xFF), blue: linear(hex & 0xFF))
    }

    @Test func lightTintsGetADarkLabelAndDarkTintsAWhiteOne() {
        #expect(!ProminentContrast.usesDarkLabel(on: luminance(0x2477B8)))
        #expect(ProminentContrast.usesDarkLabel(on: luminance(0x5AB0EA)))
        #expect(!ProminentContrast.usesDarkLabel(on: luminance(0x2B4170)))
        #expect(ProminentContrast.usesDarkLabel(on: luminance(0xE3B04B)))
    }
}

struct ProgressBarTests {
    @Test func valuesStayBetweenZeroAndOne() {
        #expect(ProgressBar.clamped(-0.5) == 0)
        #expect(ProgressBar.clamped(0.4) == 0.4)
        #expect(ProgressBar.clamped(3) == 1)
        #expect(ProgressBar.clamped(.nan) == 0)
        #expect(ProgressBar.clamped(.infinity) == 1)
    }
}
