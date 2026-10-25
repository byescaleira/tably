import XCTest

#if os(iOS)
    final class ProTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testForYouPicksFromTodaysFeed() {
            let app = XCUIApplication.tably()
            app.launchArguments += ["-tably.developer.openURL", "tably://developer/home-sample"]
            app.launch()
            XCTAssertTrue(app.reveal(app.staticTexts["For You"]))
            capture("home-for-you")
        }

        @MainActor func testAPostCanBeSummarized() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.store.plan", "pro",
                "-tably.developer.sampleSummary", "YES",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let summarize = app.buttons["Summarize"].firstMatch
            XCTAssertTrue(
                app.navigationBars.buttons["Share"].firstMatch.waitForExistence(timeout: 30))
            var swipes = 0
            while !(summarize.exists && summarize.isHittable) && swipes < 12 {
                app.swipeDown()
                swipes += 1
            }
            XCTAssertTrue(app.reveal(summarize))
            capture("post-summarize")
            summarize.tap()
            XCTAssertTrue(app.reveal(app.staticTexts["Summary"].firstMatch))
            capture("post-summary")
        }

        @MainActor func testTheSavedInviteOpensThePaywall() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.store.plan", "free", "-tably.library.scope", "saved",
                "-tably.developer.openURL", "tably://library",
            ]
            app.launch()
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            let invite = app.buttons["See Tably Pro"].firstMatch
            XCTAssertTrue(app.reveal(invite))
            capture("library-saved-invite")
            invite.tap()
            let subscribe = app.buttons["pro.subscribe"].firstMatch
            XCTAssertTrue(subscribe.waitForExistence(timeout: 15))
            XCTAssertTrue(app.buttons["pro.plan.yearly"].firstMatch.waitForExistence(timeout: 15))
            capture("paywall")
            let monthly = app.buttons["pro.plan.monthly"].firstMatch
            for _ in 0..<12
            where !(monthly.isHittable && monthly.frame.maxY < app.windowHeight * 0.6) {
                app.swipeUp()
            }
            capture("paywall-plans")
        }

        @MainActor func testAProMemberSavesAPostAndFindsItInTheLibrary() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.store.plan", "pro",
                "-tably.developer.openURL",
                "tably://welovetech/sera-que-esse-sera-o-futuro-do-dev",
            ]
            app.launch()
            let save = app.buttons["content.save"].firstMatch
            XCTAssertTrue(save.waitForExistence(timeout: 30))
            if save.label == "Remove from Saved" { save.tap() }
            XCTAssertTrue(app.buttons["Save"].firstMatch.waitForExistence(timeout: 5))
            app.buttons["Save"].firstMatch.tap()
            XCTAssertTrue(
                app.buttons["Remove from Saved"].firstMatch.waitForExistence(timeout: 10))
            capture("post-saved")
            app.buttons["BackButton"].firstMatch.tap()
            XCTAssertTrue(app.openSection("Library"))
            let scope = app.navigationBars.buttons.matching(
                NSPredicate(format: "label IN %@", ["Liked", "Read", "Rated", "Saved"])
            ).firstMatch
            XCTAssertTrue(scope.waitForExistence(timeout: 10))
            scope.tap()
            app.buttons["Saved"].firstMatch.tap()
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'futuro do dev'"))
                .firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 15))
            XCTAssertTrue(
                app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Downloaded'"))
                    .firstMatch.waitForExistence(timeout: 30))
            capture("library-saved")
        }

        @MainActor func testSettingsShowTheProPlanAndTheReadingThemes() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.store.plan", "pro", "-tably.developer.openURL",
                "tably://settings",
            ]
            app.launch()
            let row = app.buttons["pro.settings"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 30))
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            capture("settings-pro-row")
            row.tap()
            XCTAssertTrue(app.buttons["pro.switch"].firstMatch.waitForExistence(timeout: 10))
            capture("settings-pro")
            app.buttons["pro.switch"].firstMatch.tap()
            XCTAssertTrue(
                app.buttons["pro.switch.confirm"].firstMatch.waitForExistence(timeout: 10))
            capture("plan-switch")
            app.buttons["Not Now"].firstMatch.tap()
            app.buttons["BackButton"].firstMatch.tap()
            let appearance = app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Appearance'")
            ).firstMatch
            XCTAssertTrue(app.reveal(appearance))
            appearance.tap()
            let sepia = app.buttons["Sepia"].firstMatch
            XCTAssertTrue(app.reveal(sepia))
            sepia.tap()
            capture("appearance-pro")
        }

        @MainActor func testAMutedWordLeavesTheFeed() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.store.plan", "pro", "-tably.feed.kind", "tabNews",
                "-tably.developer.openURL", "tably://settings",
            ]
            app.launch()
            let filters = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Filters'"))
                .firstMatch
            XCTAssertTrue(app.reveal(filters, timeout: 60))
            filters.tap()
            let field = app.textFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            field.tap()
            field.typeText("de\n")
            XCTAssertTrue(app.staticTexts["de"].firstMatch.waitForExistence(timeout: 10))
            capture("filters")
            app.buttons["Feed"].firstMatch.tap()
            let hidden = app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS 'hidden by your filters'")
            ).firstMatch
            XCTAssertTrue(hidden.waitForExistence(timeout: 60))
            capture("feed-filtered")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
