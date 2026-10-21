import XCTest

#if os(iOS)
    final class AccountTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAWrongPasswordStaysOnTheFormWithTheReason() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://account"]
            app.launch()
            XCTAssertTrue(app.staticTexts["Join TabNews"].waitForExistence(timeout: 30))
            capture("account-invitation")
            app.buttons["Sign In"].firstMatch.tap()
            let email = app.textFields["Email"]
            XCTAssertTrue(email.waitForExistence(timeout: 10))
            let submit = app.navigationBars.buttons["Sign In"]
            XCTAssertFalse(submit.isEnabled)
            email.tap()
            email.typeText("tably.check@example.com")
            let password = app.secureTextFields["Password"]
            password.tap()
            password.typeText("wrongpass123")
            XCTAssertTrue(submit.isEnabled)
            submit.tap()
            let reason = app.staticTexts["The email or password doesn't match."]
            XCTAssertTrue(reason.waitForExistence(timeout: 30))
            XCTAssertEqual(email.value as? String, "tably.check@example.com")
            XCTAssertNotEqual(password.value as? String, "Password")
            XCTAssertFalse((password.value as? String ?? "").isEmpty)
            capture("sign-in-wrong-password")
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(app.staticTexts["Join TabNews"].waitForExistence(timeout: 10))
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
