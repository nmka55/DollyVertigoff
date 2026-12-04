import XCTest

/// D-120, D-128: first launch goes intro → permissions → camera, and each step shows
/// once. The permissions page's Continue is not tapped here: it would show system prompts.
@MainActor
final class IntroFlowUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// A real first launch: the permissions page appears only while something is unasked,
    /// so the Simulator's answers are reset first (I-01).
    private func launchFresh() -> XCUIApplication {
        let app = XCUIApplication()
        for resource in [XCUIProtectedResource.camera, .microphone, .photos] { app.resetAuthorizationStatus(for: resource) }
        app.launchArguments += ["-introCompleted", "NO", "-permissionsStepCompleted", "NO"]
        app.launch()
        return app
    }

    /// Waits until the element lies fully inside the window: a paging view keeps the
    /// neighbouring pages in the tree, so "exists" alone does not prove a page changed (J-05).
    private func waitUntilOnScreen(_ element: XCUIElement, in app: XCUIApplication, timeout: TimeInterval = 10) -> Bool {
        let onScreen = NSPredicate { _, _ in element.exists && app.windows.firstMatch.frame.contains(element.frame) }
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: onScreen, object: nil)], timeout: timeout) == .completed
    }

    func testIntroPagesLeadToThePermissionsPage() {
        let app = launchFresh()
        XCTAssertTrue(waitUntilOnScreen(app.staticTexts["The Vertigo Effect"], in: app))
        app.buttons["Next"].tap()
        XCTAssertTrue(waitUntilOnScreen(app.staticTexts["A Dolly Zoom, Automatically"], in: app))
        app.buttons["Next"].tap()
        XCTAssertTrue(waitUntilOnScreen(app.staticTexts["Walk While It Zooms"], in: app))
        XCTAssertTrue(app.buttons["Get Started"].exists)
        sleep(2)  // let the page's video start
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Intro page 3"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["Get Started"].tap()

        // Apple's rule for a screen before the system prompts: one button, "Continue",
        // no "Allow", no way to skip.
        XCTAssertTrue(app.staticTexts["Before You Start"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Continue"].exists)
        XCTAssertFalse(app.buttons["Allow"].exists)
        XCTAssertFalse(app.buttons["Skip"].exists)
        XCTAssertFalse(app.buttons["Not Now"].exists)
    }

    func testSkipGoesStraightToThePermissionsPage() {
        let app = launchFresh()
        XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 10))
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.staticTexts["Before You Start"].waitForExistence(timeout: 5))
    }
}
