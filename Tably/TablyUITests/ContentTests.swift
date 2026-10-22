import XCTest

#if os(iOS)
    final class ContentTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        override func tearDown() async throws {
            await MainActor.run { XCUIDevice.shared.orientation = .portrait }
        }

        @MainActor func testThePostReadsItsHeaderAndSourceSeparately() {
            let app = XCUIApplication.tably()
            app.launch()
            XCTAssertTrue(app.buttons["Relevant"].firstMatch.waitForExistence(timeout: 30))
            app.buttons["Recent"].firstMatch.tap()
            let withSource = app.buttons.matching(
                NSPredicate(
                    format: "label MATCHES %@",
                    ".*, [a-z0-9-]+([.][a-z0-9-]+)*[.][a-z]{2,}, -?[0-9]+ tabcoins?, .*")
            )
            .firstMatch
            var swipes = 0
            while !withSource.exists && swipes < 8 {
                app.swipeUp()
                swipes += 1
            }
            XCTAssertTrue(withSource.waitForExistence(timeout: 10))
            withSource.tap()
            let source = app.links.matching(NSPredicate(format: "label BEGINSWITH 'Source: '"))
                .firstMatch
            XCTAssertTrue(source.waitForExistence(timeout: 15))
            XCTAssertGreaterThanOrEqual(source.frame.height, 44)
            let header = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS 'comment'"))
                .allElementsBoundByIndex
                .first { $0.isHittable && $0.frame.maxY <= source.frame.minY + 1 }
            XCTAssertNotNil(header)
            XCTAssertFalse(header?.label.contains("Source: ") ?? true)
            let labels = XCTAttachment(
                string: "header: \(header?.label ?? "-")\nsource: \(source.label)")
            labels.name = "voiceover-labels"
            labels.lifetime = .keepAlways
            add(labels)
            capture("post-portrait")
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(source.waitForExistence(timeout: 5))
            capture("post-landscape")
        }

        @MainActor func testAMissingPostOffersBack() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://filipedeschamps/tably-post-that-does-not-exist",
            ]
            app.launch()
            XCTAssertTrue(
                app.staticTexts["This post isn't available"].waitForExistence(timeout: 30))
            capture("post-missing")
            app.buttons["Back"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Relevant"].firstMatch.waitForExistence(timeout: 10))
        }

        @MainActor func testACommentCollapsesAndExpands() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let comment = app.buttons.matching(NSPredicate(format: "value == 'Expanded'"))
                .firstMatch
            scroll(app.scrollViews.firstMatch, to: comment)
            XCTAssertTrue(comment.isHittable)
            let label = comment.label
            comment.tap()
            let collapsed = app.buttons.matching(
                NSPredicate(format: "value == 'Collapsed' AND label BEGINSWITH %@", label)
            )
            .firstMatch
            XCTAssertTrue(collapsed.waitForExistence(timeout: 5))
            let labels = XCTAttachment(string: "expanded: \(label)\ncollapsed: \(collapsed.label)")
            labels.name = "comment-labels"
            labels.lifetime = .keepAlways
            add(labels)
            capture("comment-collapsed")
            collapsed.tap()
            XCTAssertTrue(
                app.buttons.matching(
                    NSPredicate(format: "value == 'Expanded' AND label == %@", label)
                )
                .firstMatch.waitForExistence(timeout: 5))
        }

        @MainActor func testTheAuthorOpensTheProfile() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let author = app.buttons["View Profile of welovetech"].firstMatch
            XCTAssertTrue(author.waitForExistence(timeout: 30))
            XCTAssertGreaterThanOrEqual(author.frame.height, 44)
            let title = app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH 'Será que esse será'")
            ).firstMatch
            let details = app.descendants(matching: .any)
                .matching(
                    NSPredicate(format: "label CONTAINS 'comment' AND label CONTAINS 'ago'")
                )
                .firstMatch
            XCTAssertTrue(title.exists)
            XCTAssertTrue(details.exists)
            XCTAssertLessThan(title.frame.minY, author.frame.minY)
            XCTAssertLessThan(author.frame.minY, details.frame.minY)
            let labels = XCTAttachment(
                string: "title: \(title.label)\nauthor: \(author.label)\ndetails: \(details.label)")
            labels.name = "post-header-labels"
            labels.lifetime = .keepAlways
            add(labels)
            author.tap()
            XCTAssertTrue(app.buttons["Posts"].firstMatch.waitForExistence(timeout: 30))
            XCTAssertTrue(app.navigationBars["welovetech"].exists)
            capture("profile")
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(app.buttons["Posts"].firstMatch.waitForExistence(timeout: 5))
            capture("profile-landscape")
        }

        @MainActor func testThePostAndACommentTranslateInPlace() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.sampleTranslation", "YES",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let translate = app.buttons["Translate"]
            XCTAssertTrue(translate.waitForExistence(timeout: 30))
            let post = app.scrollViews.firstMatch
            scroll(post, to: translate)
            capture("translation-offer")
            translate.tap()
            let original = app.buttons["See Original"]
            XCTAssertTrue(original.waitForExistence(timeout: 10))
            XCTAssertGreaterThanOrEqual(original.frame.height, 44)
            XCTAssertTrue(app.staticTexts["Translated from Portuguese"].exists)
            XCTAssertTrue(app.staticTexts["SERÁ QUE ESSE SERÁ O FUTURO DO DEV?"].exists)
            capture("translation-post")
            original.tap()
            XCTAssertTrue(translate.waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts["Será que esse será o futuro do dev?"].exists)
            let comment = app.buttons.matching(NSPredicate(format: "value == 'Expanded'"))
                .firstMatch
            scroll(post, to: comment)
            XCTAssertTrue(comment.isHittable)
            comment.press(forDuration: 1)
            let menuTranslate = app.collectionViews.buttons["Translate"]
            XCTAssertTrue(menuTranslate.waitForExistence(timeout: 5))
            menuTranslate.tap()
            let commentOriginal = app.buttons["See Original"]
            XCTAssertTrue(commentOriginal.waitForExistence(timeout: 10))
            capture("translation-comment")
            scroll(post, to: commentOriginal)
            capture("translation-comment-control")
        }

        @MainActor func testVotingWithoutAnAccountAsksToSignIn() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let window = app.scrollViews.firstMatch
            let upvote = app.buttons["Rate Up"].firstMatch
            XCTAssertTrue(upvote.waitForExistence(timeout: 30))
            scroll(window, to: upvote)
            capture("vote-post")
            upvote.tap()
            XCTAssertTrue(app.staticTexts["Your TabNews Account"].waitForExistence(timeout: 10))
            capture("vote-sign-in")
            app.navigationBars.buttons["Cancel"].tap()
            let comment = app.buttons.matching(NSPredicate(format: "value == 'Expanded'"))
                .firstMatch
            scroll(window, to: comment)
            capture("vote-comment")
        }

        @MainActor func testCommentingWithoutAnAccountAsksToSignIn() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let window = app.scrollViews.firstMatch
            let comment = app.buttons["Add a Comment"].firstMatch
            XCTAssertTrue(window.waitForExistence(timeout: 30))
            scroll(window, to: comment)
            capture("comment-button")
            comment.tap()
            XCTAssertTrue(app.staticTexts["Your TabNews Account"].waitForExistence(timeout: 10))
        }

        @MainActor func testARefusedVoteSaysWhy() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.sampleVoteError", "YES",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let window = app.scrollViews.firstMatch
            let message = app.staticTexts[
                "You've rated this too many times. Try again in 72 hours."
            ].firstMatch
            XCTAssertTrue(message.waitForExistence(timeout: 30))
            scroll(window, to: message)
            capture("vote-error-post")
            let comment = app.buttons.matching(NSPredicate(format: "value == 'Expanded'"))
                .firstMatch
            scroll(window, to: comment)
            capture("vote-error-comment")
        }

        @MainActor func testAFailedTranslationOffersAnotherTry() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.sampleTranslation", "fail",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let translate = app.buttons["Translate"]
            XCTAssertTrue(translate.waitForExistence(timeout: 30))
            let post = app.scrollViews.firstMatch
            scroll(post, to: translate)
            translate.tap()
            XCTAssertTrue(
                app.staticTexts["Couldn't translate this post."].waitForExistence(timeout: 10))
            let retry = app.buttons["Try Again"]
            XCTAssertTrue(retry.exists)
            scroll(post, to: retry)
            capture("translation-failure")
        }

        @MainActor private func scroll(_ container: XCUIElement, to element: XCUIElement) {
            var swipes = 0
            while !(element.exists && element.isHittable) && swipes < 40 {
                container.swipeUp(velocity: .slow)
                swipes += 1
            }
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
