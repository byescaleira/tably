import XCTest

#if os(iOS)
    final class LibraryTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testALikedAndHalfReadPostShowsUpInTheLibraryAndHome() {
            clearHistory()
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let like = app.navigationBars.buttons["Like"].firstMatch
            let unlike = app.navigationBars.buttons["Unlike"].firstMatch
            XCTAssertTrue(like.waitForExistence(timeout: 30) || unlike.exists)
            if unlike.exists { unlike.tap() }
            XCTAssertTrue(like.waitForExistence(timeout: 5))
            like.tap()
            XCTAssertTrue(
                app.navigationBars.buttons["Unlike"].firstMatch.waitForExistence(timeout: 5))
            capture("post-liked")
            let scroll = app.scrollViews.firstMatch
            let isLarge = scroll.staticTexts.firstMatch.frame.height > 80
            for _ in 0..<(isLarge ? 12 : 2) {
                scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                    .press(
                        forDuration: 0.1,
                        thenDragTo: scroll.coordinate(
                            withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
            }
            app.buttons["BackButton"].firstMatch.tap()
            XCTAssertTrue(app.openSection("Library"))
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'futuro do dev'"))
                .firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            capture("library-liked")
            XCTAssertTrue(chooseScope("Read", in: app))
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            capture("library-read")
            XCTAssertTrue(app.openSection("Home"))
            XCTAssertTrue(app.reveal(app.staticTexts["Continue Reading"]))
            capture("home-continue")
            let continuing = app.buttons.matching(
                NSPredicate(format: "label CONTAINS 'futuro do dev'")
            ).firstMatch
            XCTAssertTrue(app.reveal(continuing))
            continuing.tap()
            let title = app.navigationBars.staticTexts.matching(
                NSPredicate(format: "label CONTAINS 'futuro do dev'")
            ).firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 15))
            capture("post-resumed")
        }

        @MainActor private func clearHistory() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://library"]
            app.launch()
            XCTAssertTrue(chooseScope("Read", in: app))
            let menu = app.navigationBars.buttons["Read"].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 10))
            menu.tap()
            let clear = app.buttons["Clear History"].firstMatch
            if clear.waitForExistence(timeout: 3) {
                clear.tap()
                XCTAssertTrue(
                    app.staticTexts["Clear Your Reading History?"].waitForExistence(timeout: 10))
                capture("clear-history-guide")
                app.buttons["Clear History"].firstMatch.tap()
                XCTAssertTrue(
                    app.staticTexts["Posts you read stay here"].waitForExistence(timeout: 10))
                capture("library-read-empty")
            } else {
                app.tap()
            }
            app.terminate()
        }

        @MainActor private func chooseScope(_ title: String, in app: XCUIApplication) -> Bool {
            let menu = app.navigationBars.buttons.matching(
                NSPredicate(format: "label IN %@", ["Liked", "Read", "Rated"])
            ).firstMatch
            guard menu.waitForExistence(timeout: 10) else { return false }
            menu.tap()
            let option = app.buttons[title].firstMatch
            guard option.waitForExistence(timeout: 5) else { return false }
            option.tap()
            return true
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
