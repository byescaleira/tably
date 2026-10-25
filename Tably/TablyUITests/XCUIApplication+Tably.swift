import XCTest

@MainActor
extension XCUIApplication {
    static func tably() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-tably.terms.accepted", "YES",
            "-tably.onboarding.done", "YES", "-tably.tips.hidden", "YES", "-tably.paywall.offers",
            "NO",
        ]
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

    var windowHeight: CGFloat {
        windows.firstMatch.frame.height
    }

    func waitForSections() -> Bool {
        buttons["Feed"].firstMatch.waitForExistence(timeout: 30)
    }

    #if !os(tvOS)
        func chooseOrder(_ title: String) -> Bool {
            let menu = navigationBars.buttons.matching(
                NSPredicate(format: "label IN %@", ["Relevant", "Recent"])
            ).firstMatch
            guard menu.waitForExistence(timeout: 30) else { return false }
            menu.tap()
            let option = buttons[title].firstMatch
            guard option.waitForExistence(timeout: 5) else { return false }
            option.tap()
            return true
        }
    #endif

    #if !os(tvOS)
        func openDrafts() -> Bool {
            let write = navigationBars.buttons["New Post"].firstMatch
            guard write.waitForExistence(timeout: 30) else { return false }
            write.press(forDuration: 1)
            let drafts = buttons["Drafts"].firstMatch
            guard drafts.waitForExistence(timeout: 5) else { return false }
            drafts.tap()
            return navigationBars["Drafts"].waitForExistence(timeout: 10)
        }

        func openSection(_ title: String) -> Bool {
            buttons[title].firstMatch.tap()
            return navigationBars[title].waitForExistence(timeout: 10)
                || navigationBars.staticTexts[title].firstMatch.waitForExistence(timeout: 5)
        }
    #endif
}
