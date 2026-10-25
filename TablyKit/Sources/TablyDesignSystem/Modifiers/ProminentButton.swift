import SwiftUI

extension View {
    @ViewBuilder public func prominentButton() -> some View {
        #if os(visionOS)
            buttonStyle(.borderedProminent).modifier(ProminentLabel())
        #else
            buttonStyle(.glassProminent).modifier(ProminentLabel())
        #endif
    }

    public func primaryButton() -> some View {
        prominentButton()
            .controlSize(.large)
            .buttonSizing(.flexible)
            .font(.headline.weight(.bold))
            .fontDesign(.rounded)
    }
}

public enum ProminentContrast {
    public static let minimum = 4.5

    public static func luminance(red: Float, green: Float, blue: Float) -> Double {
        0.2126 * Double(red) + 0.7152 * Double(green) + 0.0722 * Double(blue)
    }

    public static func usesDarkLabel(on luminance: Double) -> Bool {
        let white = 1.05 / (luminance + 0.05)
        let black = (luminance + 0.05) / 0.05
        return white < minimum && black > white
    }
}

private struct ProminentLabel: ViewModifier {
    @Environment(\.appTint) private var appTint
    @Environment(\.self) private var environment

    func body(content: Content) -> some View {
        let tint = appTint.resolve(in: environment)
        let luminance = ProminentContrast.luminance(
            red: tint.linearRed, green: tint.linearGreen, blue: tint.linearBlue)
        content.foregroundStyle(ProminentContrast.usesDarkLabel(on: luminance) ? .black : .white)
    }
}
