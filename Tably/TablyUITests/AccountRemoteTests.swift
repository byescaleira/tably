import XCTest

#if os(tvOS)
    final class AccountRemoteTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheTVOffersSignInWithIPhone() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://account"]
            app.launch()
            let pair = app.buttons["Sign In with iPhone"]
            XCTAssertTrue(pair.waitForExistence(timeout: 30))
            XCTAssertTrue(app.staticTexts["Join TabNews"].exists)
            XCTAssertFalse(app.buttons["Create Account"].exists)
            let remote = XCUIRemote.shared
            var presses = 0
            while !pair.hasFocus && presses < 6 {
                remote.press(presses < 2 ? .right : .down)
                presses += 1
            }
            XCTAssertTrue(pair.hasFocus)
            capture("tv-account-invitation")
            remote.press(.select)
            let unsupported = app.staticTexts["Signing in with iPhone needs an Apple TV 4K."]
            XCTAssertTrue(unsupported.waitForExistence(timeout: 15))
            XCTAssertTrue(pair.exists)
            capture("tv-pairing-unsupported")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
