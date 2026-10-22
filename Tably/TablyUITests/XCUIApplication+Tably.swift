import XCTest

@MainActor
extension XCUIApplication {
    static func tably() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if let tint = ProcessInfo.processInfo.environment["TABLY_TINT"] {
            app.launchArguments += ["-tably.settings.tint", tint]
        }
        return app
    }

    func reveal(_ element: XCUIElement, swipes: Int = 6) -> Bool {
        var count = 0
        while !(element.exists && element.isHittable) && count < swipes {
            swipeUp()
            count += 1
        }
        return element.waitForExistence(timeout: 5)
    }

    var windowWidth: CGFloat {
        windows.firstMatch.frame.width
    }

    func waitForSections() -> Bool {
        buttons["Settings"].firstMatch.waitForExistence(timeout: 30)
    }

    #if !os(tvOS)
        func openSettings() -> Bool {
            buttons["Settings"].firstMatch.tap()
            return navigationBars["Settings"].waitForExistence(timeout: 10)
        }
    #endif
}
