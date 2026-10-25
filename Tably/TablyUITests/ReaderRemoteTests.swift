import XCTest

#if os(tvOS)
    final class ReaderRemoteTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = false
        }

        @MainActor func testTheRemoteTurnsThePagesAndReachesTheComments() {
            let app = XCUIApplication.tably()
            app.launchArguments += [
                "-tably.developer.openURL",
                "tably://rabitIA/como-rodo-6-apps-em-producao-numa-vps-de-3-6-gb-com-docker-swarm-traefik-e-os-perrengues-que-os-tutoriais-nao-contam",
            ]
            app.launch()
            let reader = app.buttons.matching(NSPredicate(format: "value BEGINSWITH 'Page'"))
                .firstMatch
            XCTAssertTrue(reader.waitForExistence(timeout: 30))
            XCTAssertTrue(
                app.descendants(matching: .any)["Opening Tably"].waitForNonExistence(timeout: 30))
            capture("reader-first")
            let second = app.buttons.matching(NSPredicate(format: "value BEGINSWITH 'Pages 3'"))
                .firstMatch
            for _ in 0..<3 where !second.exists {
                XCUIRemote.shared.press(.right)
                _ = second.waitForExistence(timeout: 3)
            }
            XCTAssertTrue(second.exists)
            capture("reader-second")
            for _ in 0..<20 where !Self.isLastSpread(reader.value as? String) {
                XCUIRemote.shared.press(.right)
            }
            XCTAssertTrue(Self.isLastSpread(reader.value as? String))
            let last = reader.value as? String
            XCUIRemote.shared.press(.select)
            XCTAssertTrue(app.staticTexts["Comments"].waitForExistence(timeout: 10))
            capture("reader-comments")
            XCUIRemote.shared.press(.menu)
            let back = app.buttons.matching(NSPredicate(format: "value == %@", last ?? ""))
                .firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 10))
        }

        private static func isLastSpread(_ value: String?) -> Bool {
            let numbers = (value ?? "").split { !$0.isNumber }.compactMap { Int($0) }
            guard let total = numbers.last, let first = numbers.first else { return false }
            return first + 1 >= total
        }

        @MainActor private func capture(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }
#endif
