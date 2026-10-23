import XCTest

#if os(iOS)
    final class FeedLayoutTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        override func tearDown() async throws {
            await MainActor.run { XCUIDevice.shared.orientation = .portrait }
        }

        @MainActor func testTheFeedFitsTheReadingColumnInLandscape() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://feed"]
            app.launch()
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'tabcoin'"))
                .firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 30))
            capture("feed-portrait")
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            let window = app.windows.firstMatch.frame
            XCTAssertGreaterThan(window.width, window.height)
            XCTAssertLessThanOrEqual(row.frame.width, window.width)
            capture("feed-landscape")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
