import XCTest

#if os(iOS)
    final class SafetyTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testComposingAsksForTheTermsFirst() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.terms.accepted", "NO", "-tably.developer.openURL",
                "tably://developer/compose-post",
            ]
            app.launch()
            XCTAssertTrue(app.staticTexts["Before You Join In"].waitForExistence(timeout: 20))
            capture("terms-guide")
            app.buttons["Agree"].firstMatch.tap()
            XCTAssertFalse(app.staticTexts["Before You Join In"].waitForExistence(timeout: 3))
            capture("terms-agreed")
        }

        @MainActor func testAPostIsHiddenAndAPersonBlockedFromTheFeed() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://feed"]
            app.launch()
            let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS 'tabcoin'"))
            XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 30))
            let first = rows.element(boundBy: 0)
            let hiddenLabel = first.label
            first.press(forDuration: 1.2)
            let hide = app.buttons["Hide Post"].firstMatch
            XCTAssertTrue(hide.waitForExistence(timeout: 5))
            capture("feed-menu")
            hide.tap()
            XCTAssertFalse(
                app.buttons.matching(NSPredicate(format: "label == %@", hiddenLabel)).firstMatch
                    .waitForExistence(timeout: 3))
            rows.element(boundBy: 0).press(forDuration: 1.2)
            let block = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Block @'"))
                .firstMatch
            XCTAssertTrue(block.waitForExistence(timeout: 5))
            block.tap()
            XCTAssertTrue(
                app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Block @'"))
                    .firstMatch.waitForExistence(timeout: 5))
            capture("block-guide")
            let guide = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Block @'"))
                .firstMatch
            app.buttons["Block"].firstMatch.tap()
            XCTAssertTrue(guide.waitForNonExistence(timeout: 5))
            app.terminate()

            let settings = XCUIApplication.tably()
            settings.launchArguments += ["-tably.developer.openURL", "tably://settings"]
            settings.launch()
            let hidden = settings.buttons["Hidden Posts"].firstMatch
            XCTAssertTrue(settings.reveal(hidden))
            capture("settings-content")
            hidden.tap()
            XCTAssertTrue(
                settings.buttons.matching(NSPredicate(format: "label CONTAINS 'tabcoin'"))
                    .firstMatch.waitForExistence(timeout: 10)
                    || settings.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Hidden'"))
                        .firstMatch.waitForExistence(timeout: 5)
            )
            capture("hidden-posts")
            settings.terminate()
            settings.launch()
            let blocked = settings.buttons["Blocked People"].firstMatch
            XCTAssertTrue(settings.reveal(blocked))
            blocked.tap()
            XCTAssertTrue(settings.buttons["Unblock"].firstMatch.waitForExistence(timeout: 10))
            capture("blocked-people")
            settings.terminate()
            settings.launch()
            let about = settings.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'About Tably'")
            ).firstMatch
            XCTAssertTrue(settings.reveal(about))
            about.tap()
            XCTAssertTrue(
                settings.staticTexts.matching(
                    NSPredicate(format: "label BEGINSWITH 'An independent app'")
                ).firstMatch.waitForExistence(timeout: 10))
            capture("about")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
