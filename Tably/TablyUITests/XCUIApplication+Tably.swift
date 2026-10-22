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

    #if !os(tvOS)
        func reveal(_ element: XCUIElement, timeout: TimeInterval = 30) -> Bool {
            let deadline = Date.now.addingTimeInterval(timeout)
            while !(element.exists && element.isHittable) && Date.now < deadline {
                if !element.waitForExistence(timeout: 2) { swipeUp() }
            }
            return element.exists
        }
    #endif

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
