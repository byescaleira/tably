import XCTest

#if os(iOS)
    final class VoicesTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor private func launch(voices: Bool, url: String) -> XCUIApplication {
            let app = XCUIApplication.tably()
            let flags =
                voices
                ? "<dict><key>pro</key><true/><key>voices</key><true/></dict>"
                : "<dict><key>pro</key><true/></dict>"
            app.launchArguments += [
                "-tably.flags.overrides", flags, "-tably.developer.sampleVoices", "YES",
                "-tably.developer.openURL", url,
            ]
            app.launch()
            return app
        }

        @MainActor func testSettingsOpenVoicesOnlyWithTheFlag() {
            let hidden = launch(voices: false, url: "tably://settings")
            XCTAssertTrue(hidden.reveal(hidden.buttons["Reset Taste Profile"].firstMatch))
            XCTAssertFalse(hidden.buttons["Voices"].exists)
            hidden.terminate()

            let app = launch(voices: true, url: "tably://settings")
            let row = app.buttons["Voices"].firstMatch
            XCTAssertTrue(app.reveal(row))
            capture("settings-voices-row")
            row.tap()
            XCTAssertTrue(hero(in: app).waitForExistence(timeout: 10))
        }

        @MainActor func testAVoiceIsDownloadedChosenAndDeleted() {
            let app = launch(voices: true, url: "tably://developer/voices")
            XCTAssertTrue(hero(in: app).waitForExistence(timeout: 10))
            capture("voices")
            let downloads = app.buttons.matching(identifier: "Download")
            let lunaInUse = app.descendants(matching: .any).matching(
                NSPredicate(format: "label BEGINSWITH 'Luna' AND label ENDSWITH 'In Use'"))
            XCTAssertTrue(app.reveal(downloads.firstMatch))
            downloads.firstMatch.tap()
            XCTAssertTrue(lunaInUse.firstMatch.waitForExistence(timeout: 10))
            capture("voices-downloaded")
            lunaInUse.firstMatch.swipeLeft()
            let delete = app.buttons["Delete"].firstMatch
            XCTAssertTrue(delete.waitForExistence(timeout: 5))
            delete.tap()
            XCTAssertTrue(app.staticTexts["Delete Luna?"].waitForExistence(timeout: 5))
            capture("voices-delete-guide")
            app.buttons["Delete"].firstMatch.tap()
            XCTAssertTrue(lunaInUse.firstMatch.waitForNonExistence(timeout: 10))
            capture("voices-deleted")
            XCTAssertTrue(downloads.firstMatch.waitForExistence(timeout: 5))
        }

        @MainActor private func hero(in app: XCUIApplication) -> XCUIElement {
            app.descendants(matching: .any).matching(
                NSPredicate(format: "label BEGINSWITH 'Listen to Posts'")
            ).firstMatch
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
