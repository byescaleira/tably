import XCTest

#if os(iOS)
    final class VoiceCreationTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testAVoiceIsRecordedTrimmedApprovedAndCreated() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.flags.overrides", "<dict><key>voices</key><true/></dict>",
                "-tably.developer.store.plan", "pro",
                "-tably.developer.sampleVoices", "YES",
                "-tably.developer.sampleRecording", "YES",
                "-tably.voices.chosen", "<dict/>",
                "-tably.developer.openURL", "tably://developer/voices",
            ]
            app.launch()
            let create = app.buttons["voices.create"].firstMatch
            XCTAssertTrue(app.reveal(create))
            create.tap()
            XCTAssertTrue(app.staticTexts["Create Your Voice"].waitForExistence(timeout: 10))
            capture("creation-source")
            app.buttons["Record"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Read This Out Loud"].waitForExistence(timeout: 10))
            let elapsed = app.staticTexts.matching(
                NSPredicate(format: "label MATCHES '0:(0[2-9]|1[0-5]) / 0:15'")
            ).firstMatch
            XCTAssertTrue(elapsed.waitForExistence(timeout: 10))
            capture("creation-recording")
            app.buttons["Stop"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Pick the Best Part"].waitForExistence(timeout: 10))
            capture("creation-excerpt")
            app.buttons["Continue"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Is This Voice Yours?"].waitForExistence(timeout: 10))
            let consent = app.switches.firstMatch
            consent.tap()
            if consent.value as? String == "0" { consent.switches.firstMatch.tap() }
            capture("creation-consent")
            app.buttons["Continue"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Name Your Voice"].waitForExistence(timeout: 10))
            capture("creation-name")
            app.buttons["Create Voice"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["Your Voice Is Ready"].waitForExistence(timeout: 15))
            capture("creation-done")
            app.buttons["Done"].firstMatch.tap()
            let created = app.descendants(matching: .any).matching(
                NSPredicate(format: "label BEGINSWITH 'My Voice'"))
            XCTAssertTrue(app.reveal(created.firstMatch))
            capture("creation-listed")
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
