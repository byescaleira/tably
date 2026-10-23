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
                "-tably.developer.openURL", url, "-tably.voices.chosen", "<dict/>",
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

        @MainActor func testTheStandardVoiceIsDownloadedChosenAndRemoved() {
            let app = launch(voices: true, url: "tably://developer/voices")
            XCTAssertTrue(hero(in: app).waitForExistence(timeout: 10))
            capture("voices")
            let download = app.buttons["Download"].firstMatch
            let inUse = app.descendants(matching: .any).matching(
                NSPredicate(format: "label BEGINSWITH 'Tabby' AND label ENDSWITH 'In Use'"))
            XCTAssertTrue(app.reveal(download))
            download.tap()
            XCTAssertTrue(inUse.element(boundBy: 1).waitForExistence(timeout: 10))
            capture("voices-downloaded")
            inUse.firstMatch.swipeLeft()
            let remove = app.buttons["Remove Download"].firstMatch
            XCTAssertTrue(remove.waitForExistence(timeout: 5))
            remove.tap()
            XCTAssertTrue(
                app.staticTexts["Remove the Portuguese (Brazil) Download?"].waitForExistence(
                    timeout: 5))
            capture("voices-remove-guide")
            app.buttons["Remove Download"].firstMatch.tap()
            XCTAssertTrue(download.waitForExistence(timeout: 10))
            capture("voices-removed")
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
