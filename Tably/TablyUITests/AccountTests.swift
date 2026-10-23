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

        @MainActor func testCreatingAnAccountChecksTheUsernameBeforeSending() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://account/sign-up"]
            app.launch()
            let username = app.textFields["Username"]
            XCTAssertTrue(username.waitForExistence(timeout: 30))
            let submit = app.navigationBars.buttons["Create Account"]
            XCTAssertFalse(submit.isEnabled)
            username.tap()
            username.typeText("fi lipe")
            XCTAssertTrue(
                app.reveal(
                    app.staticTexts["Use only letters and numbers, with no spaces or accents."]))
            capture("sign-up-invalid-username")
            username.typeText(XCUIKeyboardKey.delete.rawValue)
            username.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
            username.typeText("lipe")
            let email = app.textFields["Email"]
            XCTAssertTrue(app.reveal(email))
            email.tap()
            email.typeText("tably.check@example.com")
            let password = app.secureTextFields["Password"]
            XCTAssertTrue(app.reveal(password))
            password.tap()
            password.typeText("wrongpass123")
            XCTAssertTrue(submit.isEnabled)
            capture("sign-up-ready")
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(app.staticTexts["Join TabNews"].waitForExistence(timeout: 10))
        }

        @MainActor func testAnActivationLinkIsCheckedBeforeAndAfterSending() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://account/sign-in"]
            app.launch()
            XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 30))
            let open = app.buttons["I Have an Activation Link"]
            XCTAssertTrue(app.reveal(open))
            open.tap()
            let link = app.textFields["Activation Link"]
            XCTAssertTrue(link.waitForExistence(timeout: 10))
            capture("activation-empty")
            XCTAssertTrue(app.reveal(link))
            let activate = app.navigationBars.buttons["Activate"]
            XCTAssertFalse(activate.isEnabled)
            link.tap()
            link.typeText("8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e")
            XCTAssertTrue(activate.isEnabled)
            activate.tap()
            let reason = app.staticTexts[
                "This link expired or was already used. Sign in again and we'll email you a new one."
            ]
            XCTAssertTrue(reason.waitForExistence(timeout: 30))
            let signIn = app.collectionViews.buttons["Sign In"]
            XCTAssertTrue(app.reveal(signIn))
            capture("activation-expired")
            signIn.tap()
            XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 10))
        }

        @MainActor func testRecoveringThePasswordWalksFromEmailToANewPassword() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://account/sign-in"]
            app.launch()
            let email = app.textFields["Email"]
            XCTAssertTrue(email.waitForExistence(timeout: 30))
            email.tap()
            email.typeText("tably.check@example.com")
            let forgot = app.buttons["Forgot Password?"]
            XCTAssertTrue(app.reveal(forgot))
            forgot.tap()
            let send = app.navigationBars.buttons["Send Link"]
            XCTAssertTrue(send.waitForExistence(timeout: 10))
            XCTAssertTrue(send.isEnabled)
            capture("recovery-email")
            send.tap()
            XCTAssertTrue(app.staticTexts["Paste the Link"].waitForExistence(timeout: 30))
            capture("recovery-link")
            let link = app.textFields["Password Link"]
            XCTAssertTrue(app.reveal(link))
            link.tap()
            link.typeText("8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e")
            app.navigationBars.buttons["Continue"].tap()
            let password = app.secureTextFields["New Password"]
            XCTAssertTrue(password.waitForExistence(timeout: 10))
            password.tap()
            password.typeText("newpass1234")
            capture("recovery-password")
            app.navigationBars.buttons["Save Password"].tap()
            XCTAssertTrue(
                app.reveal(
                    app.staticTexts["This link expired or was already used. Ask for a new one."]))
            XCTAssertTrue(app.reveal(app.collectionViews.buttons["Send Another Link"]))
            capture("recovery-expired")
        }

        @MainActor func testTheProfileEditorPreviewsTheBioAndAsksBeforeDiscarding() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/profile-editor"]
            app.launch()
            let username = app.textFields["Username"]
            XCTAssertTrue(username.waitForExistence(timeout: 30))
            XCTAssertTrue(app.staticTexts["Your profile is at tabnews.com.br/tablyreader."].exists)
            let save = app.navigationBars.buttons["Save"]
            XCTAssertFalse(save.isEnabled)
            capture("profile-editor")
            username.tap()
            username.typeText(" x")
            XCTAssertTrue(
                app.reveal(
                    app.staticTexts["Use only letters and numbers, with no spaces or accents."]))
            XCTAssertFalse(save.isEnabled)
            username.typeText(XCUIKeyboardKey.delete.rawValue)
            username.typeText(XCUIKeyboardKey.delete.rawValue)
            let notifications = app.switches["Email Notifications"]
            XCTAssertTrue(app.reveal(notifications))
            notifications.switches.firstMatch.tap()
            XCTAssertTrue(save.isEnabled)
            let cancel = app.navigationBars.buttons["Cancel"]
            XCTAssertTrue(cancel.waitForExistence(timeout: 5))
            cancel.tap()
            XCTAssertTrue(app.staticTexts["Discard Changes?"].waitForExistence(timeout: 10))
            capture("profile-editor-discard")
            app.buttons["Keep Editing"].tap()
            XCTAssertTrue(save.waitForExistence(timeout: 5))
            cancel.tap()
            app.buttons["Discard"].firstMatch.tap()
            XCTAssertFalse(username.waitForExistence(timeout: 5))
        }

        @MainActor func testTheEmailConfirmationAndTheDeletionGuideFitTheScreen() {
            let confirmation = XCUIApplication.tably()
            confirmation.launchArguments += [
                "-tably.developer.openURL", "tably://developer/email-confirmation",
            ]
            confirmation.launch()
            XCTAssertTrue(
                confirmation.staticTexts["Confirm Your New Email"].waitForExistence(timeout: 30))
            XCTAssertFalse(confirmation.navigationBars.buttons["Confirm"].isEnabled)
            capture("email-confirmation")
            XCTAssertTrue(confirmation.reveal(confirmation.textFields["Confirmation Link"]))
            capture("email-confirmation-field")
            confirmation.terminate()
            let deletion = XCUIApplication.tably()
            deletion.launchArguments += [
                "-tably.developer.openURL", "tably://developer/delete-account",
            ]
            deletion.launch()
            XCTAssertTrue(
                deletion.staticTexts["Delete Your Account?"].waitForExistence(timeout: 30))
            let write = deletion.buttons["Write Email"]
            XCTAssertTrue(deletion.reveal(write))
            XCTAssertTrue(write.isEnabled)
            capture("deletion-guide")
        }

        @MainActor func testTheIPhoneAsksBeforeSigningInOnAppleTV() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/tv-sign-in"]
            app.launch()
            XCTAssertTrue(app.staticTexts["Sign In on Apple TV?"].waitForExistence(timeout: 30))
            let cancel = app.buttons["Cancel"]
            XCTAssertTrue(app.reveal(cancel))
            capture("tv-sign-in-prompt")
            cancel.tap()
            XCTAssertFalse(app.staticTexts["Sign In on Apple TV?"].waitForExistence(timeout: 5))
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
