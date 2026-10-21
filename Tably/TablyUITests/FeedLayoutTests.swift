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
            app.launch()
            let relevant = app.buttons["Relevant"].firstMatch
            XCTAssertTrue(relevant.waitForExistence(timeout: 30))
            capture("feed-portrait")
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(relevant.waitForExistence(timeout: 5))
            let window = app.windows.firstMatch.frame
            XCTAssertGreaterThan(window.width, window.height)
            XCTAssertLessThanOrEqual(relevant.frame.width, window.width)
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
