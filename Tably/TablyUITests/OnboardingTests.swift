import XCTest

#if os(iOS)
    final class OnboardingTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheWelcomeExplainsTabcoinsAndTabcash() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.onboarding.done", "NO"]
            app.launch()
            XCTAssertTrue(app.staticTexts["Welcome to Tably"].waitForExistence(timeout: 30))
            capture("welcome")
            app.buttons["Get Started"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Tabcoins"].waitForExistence(timeout: 10))
            capture("tabcoins")
            app.buttons["Continue"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Tabcash"].waitForExistence(timeout: 10))
            capture("tabcash")
            app.buttons["Continue"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["You're Ready"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["Sign In"].firstMatch.exists)
            capture("ready")
            app.buttons["Start Reading"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["You're Ready"].waitForNonExistence(timeout: 10))
            XCTAssertTrue(app.waitForSections())
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
