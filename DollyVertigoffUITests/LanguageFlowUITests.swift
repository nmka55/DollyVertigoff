import XCTest

/// Stage 1 spike (RI-1): the in-app language choice must change the whole SwiftUI interface
/// at runtime, including sheets, with no relaunch (D-004, D-028).
@MainActor
final class LanguageFlowUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Launches as a fresh install. An empty `-appLanguage` argument overrides any saved
    /// choice for this run only (UserDefaults argument domain).
    private func launchAsFreshInstall() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-appLanguage", ""]
        app.launch()
        return app
    }

    func testLanguageChoiceAppliesEverywhereWithoutRelaunch() {
        let app = launchAsFreshInstall()

        // First launch: English is preselected (D-045).
        XCTAssertTrue(app.navigationBars["Choose Your Language"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Continue"].exists)
        attachScreenshot(of: app, named: "1 First launch – English preselected")

        // Picking Монгол switches the screen immediately.
        app.buttons["Монгол"].tap()
        XCTAssertTrue(app.navigationBars["Хэлээ сонгоно уу"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "2 First launch – Mongolian highlighted")

        // Continue → main screen; the Settings sheet is in Mongolian too.
        app.buttons["Үргэлжлүүлэх"].tap()
        app.buttons["Тохиргоо"].tap()
        XCTAssertTrue(app.navigationBars["Тохиргоо"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "3 Settings – Mongolian")

        // Changing the language in Settings applies immediately (D-028).
        app.buttons["English"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "4 Settings – switched back to English")
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
