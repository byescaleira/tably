import XCTest

#if os(iOS)
    final class ComposeTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAReplyPreviewsAndKeepsItsDraftUntilDiscarded() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/compose-reply"]
            app.launch()
            XCTAssertTrue(app.navigationBars["Reply"].waitForExistence(timeout: 30))
            let leftover = app.buttons["Discard Draft"]
            if app.reveal(leftover, timeout: 5) {
                leftover.tap()
                app.buttons["Discard"].tap()
                XCTAssertTrue(leftover.waitForNonExistence(timeout: 10))
            }
            let field = app.textViews.firstMatch
            let editor = field.waitForExistence(timeout: 5) ? field : app.textFields.firstMatch
            XCTAssertTrue(app.reveal(editor))
            XCTAssertTrue(app.staticTexts["Replying to @filipe"].exists)
            XCTAssertFalse(app.buttons["Send"].isEnabled)
            capture("compose-empty")
            editor.tap()
            editor.typeText("Concordo com **tudo**.")
            XCTAssertTrue(app.reveal(app.staticTexts["Preview"]))
            XCTAssertTrue(app.buttons["Send"].isEnabled)
            capture("compose-preview")
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(app.buttons["Settings"].firstMatch.waitForExistence(timeout: 10))
            app.terminate()
            app.launch()
            let restored = app.buttons["Discard Draft"]
            XCTAssertTrue(app.reveal(restored))
            capture("compose-restored")
            restored.tap()
            let discard = app.buttons["Discard"]
            XCTAssertTrue(discard.waitForExistence(timeout: 10))
            capture("compose-discard-guide")
            discard.tap()
            XCTAssertTrue(restored.waitForNonExistence(timeout: 10))
            XCTAssertFalse(app.buttons["Send"].isEnabled)
        }

        @MainActor func testALongReplyShowsTheCounterAndTheLimit() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/compose-long"]
            app.launch()
            XCTAssertTrue(app.navigationBars["Reply"].waitForExistence(timeout: 30))
            XCTAssertFalse(app.buttons["Send"].isEnabled)
            let limit = app.staticTexts["Use up to 20,000 characters."]
            XCTAssertTrue(limit.waitForExistence(timeout: 10))
            capture("compose-limit")
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(app.navigationBars["Reply"].waitForExistence(timeout: 5))
            capture("compose-landscape")
            XCUIDevice.shared.orientation = .portrait
        }

        @MainActor func testANewPostAsksForATitleAndAValidSource() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/compose-post"]
            app.launch()
            XCTAssertTrue(app.navigationBars["New Post"].waitForExistence(timeout: 30))
            let leftover = app.buttons["Discard Draft"]
            if app.reveal(leftover, timeout: 5) {
                leftover.tap()
                app.buttons["Discard"].tap()
                XCTAssertTrue(leftover.waitForNonExistence(timeout: 10))
            }
            let title =
                app.textViews["Title"].firstMatch.exists
                ? app.textViews["Title"].firstMatch : app.textFields["Title"].firstMatch
            var swipes = 0
            while !(title.exists && title.isHittable) && swipes < 8 {
                app.swipeDown()
                swipes += 1
            }
            capture("post-empty")
            XCTAssertTrue(app.reveal(title))
            title.tap()
            title.typeText("Como aprendi Swift")
            let source = app.textFields["Source"].firstMatch
            XCTAssertTrue(app.reveal(source))
            source.tap()
            source.typeText("github.com")
            XCTAssertTrue(
                app.reveal(app.staticTexts["Use a full web address, starting with https://."]))
            capture("post-invalid-source")
            let body =
                app.textViews["Text"].firstMatch.exists
                ? app.textViews["Text"].firstMatch : app.textFields["Text"].firstMatch
            XCTAssertTrue(app.reveal(body))
            body.tap()
            body.typeText("Comecei pelo **Swift Playgrounds**.")
            XCTAssertFalse(app.buttons["Publish"].isEnabled)
            XCTAssertTrue(app.reveal(app.buttons["Save as TabNews Draft"]))
            capture("post-filled")
            app.navigationBars.buttons["Cancel"].tap()
            app.terminate()
            app.launch()
            let restored = app.buttons["Discard Draft"]
            XCTAssertTrue(app.reveal(restored))
            restored.tap()
            app.buttons["Discard"].tap()
            XCTAssertTrue(restored.waitForNonExistence(timeout: 10))
        }

        @MainActor func testTabNewsDraftsExplainWhereTheyComeFrom() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/drafts"]
            app.launch()
            XCTAssertTrue(app.staticTexts["No TabNews Drafts"].waitForExistence(timeout: 30))
            capture("drafts-empty")
            let newPost = app.buttons["New Post"].firstMatch
            XCTAssertTrue(app.reveal(newPost))
            app.scrollViews.firstMatch.swipeUp()
            capture("drafts-empty-action")
            newPost.tap()
            XCTAssertTrue(app.staticTexts["Your TabNews Account"].waitForExistence(timeout: 10))
        }

        @MainActor func testNewPostWithoutAnAccountAsksToSignIn() {
            let app = XCUIApplication.tably()
            app.launch()
            let newPost = app.navigationBars.buttons["New Post"].firstMatch
            XCTAssertTrue(newPost.waitForExistence(timeout: 30))
            capture("home-new-post")
            newPost.tap()
            XCTAssertTrue(app.staticTexts["Your TabNews Account"].waitForExistence(timeout: 10))
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
