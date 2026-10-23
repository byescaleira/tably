import XCTest

#if os(iOS)
    final class ProTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testForYouPicksFromTodaysFeed() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/home-sample"]
            app.launch()
            XCTAssertTrue(app.reveal(app.staticTexts["For You"]))
            capture("home-for-you")
        }

        @MainActor func testAPostCanBeSummarized() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.flags.overrides", "<dict><key>pro</key><true/></dict>",
                "-tably.developer.sampleSummary", "YES",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let summarize = app.buttons["Summarize"].firstMatch
            XCTAssertTrue(
                app.navigationBars.buttons["Share"].firstMatch.waitForExistence(timeout: 30))
            var swipes = 0
            while !(summarize.exists && summarize.isHittable) && swipes < 12 {
                app.swipeDown()
                swipes += 1
            }
            XCTAssertTrue(app.reveal(summarize))
            capture("post-summarize")
            summarize.tap()
            XCTAssertTrue(app.reveal(app.staticTexts["Summary"].firstMatch))
            capture("post-summary")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
