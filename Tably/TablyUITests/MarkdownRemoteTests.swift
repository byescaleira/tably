import XCTest

#if os(tvOS)
    final class MarkdownRemoteTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheRemoteReachesOpensAndScrollsPastTheDetailsCard() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/markdown"]
            app.launch()
            let title = app.staticTexts.matching(
                NSPredicate(format: "label CONTAINS 'Swift em 30'")
            )
            .firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 30))
            let remote = XCUIRemote.shared
            remote.press(.right)
            var presses = 0
            let focusedDetails = app.buttons.matching(
                NSPredicate(format: "label CONTAINS 'resposta' AND hasFocus == true")
            )
            .firstMatch
            while !focusedDetails.exists && presses < 30 {
                remote.press(.down)
                presses += 1
            }
            XCTAssertTrue(focusedDetails.exists)
            capture("details-focused")
            remote.press(.select)
            XCTAssertTrue(
                app.staticTexts.matching(NSPredicate(format: "label CONTAINS '5050'"))
                    .firstMatch.waitForExistence(timeout: 5))
            capture("details-open")
            for _ in 0..<30 { remote.press(.down) }
            XCTAssertTrue(
                app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'numeradas'"))
                    .firstMatch.isHittable)
            capture("end")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
