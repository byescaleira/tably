import XCTest

#if os(iOS)
    final class GuideTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testFinishingTheTourCountsInTheHub() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL", "tably://settings", "-tably.guides.done", "<array/>",
            ]
            app.launch()
            let guides = app.buttons["Guides"].firstMatch
            XCTAssertTrue(app.reveal(guides))
            guides.tap()
            XCTAssertTrue(app.navigationBars["Guides"].waitForExistence(timeout: 10))
            let progress = app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH '0 of '")
            ).firstMatch
            XCTAssertTrue(progress.waitForExistence(timeout: 10))
            capture("hub-start")
            let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start'"))
                .firstMatch
            XCTAssertTrue(start.waitForExistence(timeout: 10))
            start.tap()
            let next = app.buttons["Continue"].firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 10))
            capture("tour-welcome")
            next.tap()
            XCTAssertTrue(app.staticTexts["Read Today"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.staticTexts["Relevant and Recent posts from TabNews."].exists)
            capture("tour-tabs")
            next.tap()
            let done = app.buttons["Done"].firstMatch
            XCTAssertTrue(done.waitForExistence(timeout: 10))
            XCTAssertTrue(app.staticTexts["Keep What's Yours"].exists)
            capture("tour-settings-search")
            done.tap()
            let counted = app.staticTexts.matching(
                NSPredicate(format: "label BEGINSWITH '1 of '")
            ).firstMatch
            XCTAssertTrue(counted.waitForExistence(timeout: 10))
            XCTAssertTrue(app.staticTexts["Tabcoins and Tabcash"].exists)
            capture("hub-next")
        }

        @MainActor func testDeletingAPostReadsNaturallyInEachLanguage() {
            let languages = [
                ("pt-BR", "Mais", "Excluir", "Excluir esta publicação?"),
                ("fr", "Plus", "Supprimer", "Supprimer cette publication ?"),
                ("ru", "Ещё", "Удалить", "Удалить эту публикацию?"),
            ]
            for (language, more, delete, title) in languages {
                let app = XCUIApplication.tably()
                app.launchArguments += [
                    "-tably.settings.language", language,
                    "-tably.developer.previewOwner", "welovetech",
                    "-tably.developer.openURL",
                    "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
                ]
                app.launch()
                let menu = app.navigationBars.buttons[more].firstMatch
                XCTAssertTrue(menu.waitForExistence(timeout: 30))
                menu.tap()
                let action = app.buttons[delete].firstMatch
                XCTAssertTrue(action.waitForExistence(timeout: 5))
                action.tap()
                XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 10))
                capture("delete-post-guide-\(language)")
                app.terminate()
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
