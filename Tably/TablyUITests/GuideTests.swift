import XCTest

#if os(iOS)
    final class GuideTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheTourShowsTheThreeTabs() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://settings"]
            app.launch()
            let guides = app.buttons["Guides"].firstMatch
            XCTAssertTrue(app.reveal(guides))
            guides.tap()
            XCTAssertTrue(app.navigationBars["Guides"].waitForExistence(timeout: 10))
            app.swipeDown()
            let tour = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Meet Tably'"))
                .firstMatch
            XCTAssertTrue(app.reveal(tour))
            tour.tap()
            let next = app.buttons["Continue"].firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 10))
            capture("tour-welcome")
            next.tap()
            XCTAssertTrue(app.staticTexts["Three Tabs"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.staticTexts["Your profile, posts and drafts."].exists)
            capture("tour-tabs")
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
