import XCTest

#if os(iOS)
    final class HomeTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheDashboardShowsTheBalanceItsWeekAndHistory() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/home-sample"]
            app.launch()
            let hero = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS '+27 this week'")).firstMatch
            XCTAssertTrue(hero.waitForExistence(timeout: 30))
            capture("home-dashboard-top")
            app.swipeUp()
            XCTAssertTrue(app.reveal(app.staticTexts["Tabcoins, Last 14 Days"]))
            capture("home-dashboard-chart")
            app.swipeUp()
            XCTAssertTrue(app.reveal(app.staticTexts["Your Ratings"]))
            capture("home-dashboard-ratings")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
