import XCTest

#if os(iOS)
    final class ComposeTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAReplyStylesItsMarkdownAndKeepsItsDraftUntilDiscarded() {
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
            let editor = app.textViews.firstMatch
            var swipes = 0
            while !(editor.exists && editor.isHittable) && swipes < 8 {
                app.swipeDown()
                swipes += 1
            }
            XCTAssertTrue(editor.isHittable)
            XCTAssertTrue(app.staticTexts["Replying to @filipe"].exists)
            XCTAssertFalse(app.buttons["Send"].isEnabled)
            capture("compose-empty")
            editor.tap()
            editor.typeText("Concordo com **tudo**.")
            XCTAssertFalse(app.staticTexts["Preview"].exists)
            XCTAssertTrue(app.buttons["Send"].isEnabled)
            capture("compose-live-markdown")
            let bold = app.buttons["Bold"].firstMatch
            XCTAssertTrue(app.reveal(bold))
            XCTAssertTrue(app.staticTexts["Markdown Shortcuts"].exists)
            capture("compose-shortcuts")
            bold.tap()
            XCTAssertEqual(editor.value as? String, "Concordo com **tudo**.****")
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(app.buttons["Feed"].firstMatch.waitForExistence(timeout: 10))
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
            XCTAssertFalse(app.navigationBars.buttons["Publish"].isEnabled)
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

        @MainActor func testALocalDraftWaitsInDrafts() {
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
            let title = app.textFields.firstMatch
            var swipes = 0
            while !(title.exists && title.isHittable) && swipes < 8 {
                app.swipeDown()
                swipes += 1
            }
            XCTAssertTrue(title.isHittable)
            title.tap()
            title.typeText("Rascunho do teste")
            app.navigationBars.buttons["Cancel"].tap()
            XCTAssertTrue(app.openDrafts())
            let row = app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Rascunho do teste'")
            ).firstMatch
            XCTAssertTrue(app.reveal(row))
            XCTAssertTrue(app.staticTexts["On This Device"].exists)
            capture("drafts-device")
            row.press(forDuration: 1)
            app.buttons["Discard Draft"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Discard This Draft?"].waitForExistence(timeout: 10))
            capture("drafts-discard-guide")
            app.buttons["Discard"].firstMatch.tap()
            XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        }

        @MainActor func testNewPostWithoutAnAccountAsksToSignIn() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://publish"]
            app.launch()
            XCTAssertTrue(app.navigationBars["Drafts"].waitForExistence(timeout: 30))
            capture("drafts")
            app.navigationBars.buttons.element(boundBy: 0).tap()
            let newPost = app.navigationBars.buttons["New Post"].firstMatch
            XCTAssertTrue(newPost.waitForExistence(timeout: 10))
            capture("home-write")
            newPost.tap()
            XCTAssertTrue(app.staticTexts["Your TabNews Account"].waitForExistence(timeout: 10))
        }

        @MainActor func testEditingStartsFromThePublishedText() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/compose-edit"]
            app.launch()
            XCTAssertTrue(app.navigationBars["Edit Post"].waitForExistence(timeout: 30))
            let title = app.descendants(matching: .any)
                .matching(NSPredicate(format: "value BEGINSWITH 'Será que'")).firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10))
            XCTAssertFalse(app.buttons["Save as TabNews Draft"].exists)
            capture("edit-post")
        }

        @MainActor func testAnEditThatCannotLoadOffersAnotherTry() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL", "tably://developer/compose-edit-missing",
            ]
            app.launch()
            XCTAssertTrue(app.staticTexts["Couldn't load the post"].waitForExistence(timeout: 30))
            XCTAssertTrue(app.reveal(app.buttons["Try Again"]))
            XCTAssertTrue(app.buttons["Try Again"].isHittable)
            capture("edit-load-failure")
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
            XCTAssertTrue(app.buttons["Try Again"].isHittable)
            capture("edit-load-failure-end")
        }

        @MainActor func testASavedDraftSaysWhereItWent() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/draft-saved"]
            app.launch()
            XCTAssertTrue(app.staticTexts["Draft Saved on TabNews"].waitForExistence(timeout: 30))
            capture("draft-saved-guide")
            app.buttons["See Drafts"].tap()
            XCTAssertTrue(app.navigationBars["Drafts"].waitForExistence(timeout: 10))
        }

        @MainActor func testYourOwnPostOffersEditAndDelete() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.previewOwner", "welovetech",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let more = app.navigationBars.buttons["More"].firstMatch
            XCTAssertTrue(more.waitForExistence(timeout: 30))
            more.tap()
            XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 5))
            capture("own-post-menu")
            app.buttons["Delete"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Delete This Post?"].waitForExistence(timeout: 10))
            capture("delete-post-guide")
            app.buttons["Keep"].tap()
            XCTAssertTrue(app.staticTexts["Delete This Post?"].waitForNonExistence(timeout: 10))
        }

        @MainActor func testYourProfileExplainsTheBalance() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/own-profile"]
            app.launch()
            let note = app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH 'Tabcoins come from'")
            ).firstMatch
            XCTAssertTrue(
                app.staticTexts["filipedeschamps"].firstMatch.waitForExistence(timeout: 30))
            XCTAssertTrue(app.reveal(note))
            capture("own-profile-balance")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
