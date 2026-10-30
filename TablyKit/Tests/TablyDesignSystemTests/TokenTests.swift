import SwiftUI
import TablyDesignSystem
import Testing

struct TokenTests {
    @Test func theEditorGrowsUpToItsLimit() {
        #expect(CGFloat.editorHeight < .editorMaxHeight)
    }

    @Test func theTablyColumnsFitTheReadingColumn() {
        #expect(CGFloat.groupedColumn <= .readableColumn)
        #expect(CGFloat.listColumn < .inspectorMax)
    }

    @MainActor @Test func skyPassesTextContrastWithWhiteInLight() {
        var environment = EnvironmentValues()
        environment.colorScheme = .light
        #expect(ContrastCheck.ratio(of: .white, on: .tablySky, in: environment) >= 4.5)
    }
}
