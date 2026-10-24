import XCTest

#if os(iOS)
    final class TrendingTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheCloudOpensATopicAndItsPosts() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.trending.period", "week", "-tably.developer.openURL", "tably://search",
            ]
            app.launch()
            let topic = app.buttons.matching(NSPredicate(format: "label CONTAINS ', in '"))
                .firstMatch
            XCTAssertTrue(topic.waitForExistence(timeout: 90))
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            capture("trending-week")
            let period = app.navigationBars.buttons["Period: 7 Days"].firstMatch
            XCTAssertTrue(period.waitForExistence(timeout: 10))
            period.tap()
            let day = app.buttons["24 Hours"].firstMatch
            XCTAssertTrue(day.waitForExistence(timeout: 5))
            capture("trending-period")
            app.buttons["30 Days"].firstMatch.tap()
            let month = app.navigationBars.buttons["Period: 30 Days"].firstMatch
            XCTAssertTrue(month.waitForExistence(timeout: 10))
            XCTAssertTrue(topic.waitForExistence(timeout: 120))
            capture("trending-month")
            let title = topic.label.components(separatedBy: ", in ").first ?? ""
            topic.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10))
            let post = app.cells.firstMatch
            XCTAssertTrue(post.waitForExistence(timeout: 10))
            capture("trending-topic")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
