import XCTest

#if os(iOS)
    final class ListenTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAPostIsReadWithTheMiniAndFullPlayer() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.flags.overrides", "<dict><key>voices</key><true/></dict>",
                "-tably.developer.store.plan", "pro",
                "-tably.developer.sampleVoices", "YES",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let listen = app.navigationBars.buttons["Listen"].firstMatch
            XCTAssertTrue(listen.waitForExistence(timeout: 30))
            capture("post-listen")
            listen.tap()
            let next = app.buttons["Next Sentence"].firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 10))
            capture("post-mini-player")
            app.buttons["listen.mini"].firstMatch.tap()
            let progress = app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH 'Sentence '")
            ).firstMatch
            XCTAssertTrue(progress.waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["Speed"].exists || app.buttons["1×"].exists)
            capture("player")
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(next.waitForExistence(timeout: 10))
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
