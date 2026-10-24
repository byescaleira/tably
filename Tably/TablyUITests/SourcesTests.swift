import XCTest

#if os(iOS)
    final class SourcesTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAddingASuggestionShowsItsArticles() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.feed.kind", "sources", "-tably.developer.emptySources", "YES",
                "-tably.developer.openURL", "tably://feed",
            ]
            app.launch()
            let add = app.buttons["Add Source"].firstMatch
            XCTAssertTrue(add.waitForExistence(timeout: 30))
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            capture("sources-empty")
            add.tap()
            let suggestion = app.buttons["Add Swift.org Blog"].firstMatch
            XCTAssertTrue(app.buttons["Add Tecnoblog"].firstMatch.waitForExistence(timeout: 10))
            capture("sources-add")
            XCTAssertTrue(app.reveal(suggestion))
            suggestion.tap()
            XCTAssertTrue(app.images["Swift.org Blog added"].waitForExistence(timeout: 30))
            app.buttons["Done"].firstMatch.tap()
            capture("sources-added")
            let article = app.buttons.matching(
                NSPredicate(format: "label CONTAINS 'Swift.org'")
            ).firstMatch
            XCTAssertTrue(article.waitForExistence(timeout: 30))
            capture("sources-list")
            article.tap()
            XCTAssertTrue(app.navigationBars["Swift.org"].waitForExistence(timeout: 10))
            capture("sources-article")
        }

        @MainActor func testTheTitleMenuSwitchesBetweenTabNewsAndSources() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.feed.kind", "tabNews", "-tably.developer.emptySources", "YES",
                "-tably.developer.openURL", "tably://feed",
            ]
            app.launch()
            let title = titleMenu(app, "TabNews")
            XCTAssertTrue(title.waitForExistence(timeout: 30))
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            title.tap()
            let sources = app.buttons["Sources"].firstMatch
            XCTAssertTrue(sources.waitForExistence(timeout: 10))
            capture("feed-title-menu")
            sources.tap()
            XCTAssertTrue(app.buttons["Add Source"].firstMatch.waitForExistence(timeout: 10))
            XCTAssertTrue(titleMenu(app, "Sources").exists)
            capture("feed-sources")
        }

        @MainActor private func titleMenu(_ app: XCUIApplication, _ title: String) -> XCUIElement {
            app.navigationBars.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title))
                .firstMatch
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
