import XCTest

final class LaunchTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor func testLaunchShowsTheTabsAndYouHoldsTheSettings() {
        let app = XCUIApplication.tably()
        app.launch()
        XCTAssertTrue(app.waitForSections())
        XCTAssertTrue(app.buttons["Home"].firstMatch.exists)
        capture(app, "home")
        #if !os(tvOS)
            XCTAssertTrue(app.openSection("Feed"))
            capture(app, "feed")
            XCTAssertTrue(app.openSection("You"))
            let appearance = app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Appearance'")
            ).firstMatch
            XCTAssertTrue(app.reveal(appearance))
            capture(app, "you")
        #endif
    }

    @MainActor private func capture(_ app: XCUIApplication, _ name: String) {
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "\(name)-\(Int(app.windowWidth))pt"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
