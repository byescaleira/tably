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
                .matching(NSPredicate(format: "label CONTAINS 'tabcoin'"))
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
            var swipes = 0
            while !(comment.exists && comment.isHittable) && swipes < 10 {
                app.swipeUp()
                swipes += 1
            }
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
                    NSPredicate(format: "label CONTAINS 'tabcoin' AND label CONTAINS 'comment'")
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

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
