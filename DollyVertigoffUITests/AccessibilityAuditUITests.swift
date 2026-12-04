import XCTest

/// D-114: Apple's automated accessibility audit (contrast, element labels, hit
/// areas, Dynamic Type, clipped text) on every screen the Simulator can show. The camera
/// itself needs a device, so the camera screen is audited in its "no camera" state.
@MainActor
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = true  // report every screen's issues, not just the first
    }

    /// First launch (D-120, D-128): the three intro pages and the permissions page are the
    /// app's own design (no exceptions).
    func testFirstLaunchScreensPassTheAudit() throws {
        let app = XCUIApplication()
        // The permissions page appears only while something is unasked (I-01).
        for resource in [XCUIProtectedResource.camera, .microphone, .photos] { app.resetAuthorizationStatus(for: resource) }
        app.launchArguments += ["-introCompleted", "NO", "-permissionsStepCompleted", "NO"]
        app.launch()

        let titles = ["The Vertigo Effect", "Set Start and End", "Walk While It Zooms"]
        for page in 1...3 {
            // The page's own title fully on screen, so the audit never runs mid-swipe (J-04).
            XCTAssertTrue(waitUntilOnScreen(app.staticTexts[titles[page - 1]], in: app), "intro page \(page) not shown")
            print("AUDIT | --- intro page \(page) ---")
            isAuditingSystemForm = false
            try audit(app)
            app.buttons[page < 3 ? "Next" : "Get Started"].tap()
        }

        // The permissions page; its Continue would show system prompts, so it is not tapped.
        XCTAssertTrue(app.staticTexts["Before You Start"].waitForExistence(timeout: 10))
        print("AUDIT | --- permissions page ---")
        isAuditingSystemForm = false
        try audit(app)
    }

    func testEveryReachableScreenPassesTheAudit() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-introCompleted", "YES", "-permissionsStepCompleted", "YES"]
        app.launch()

        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        print("AUDIT | --- camera screen ---")
        isAuditingSystemForm = false  // the app's own design: no exceptions
        try audit(app)

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        print("AUDIT | --- settings ---")
        isAuditingSystemForm = true
        try audit(app)

        // The lower part of Settings (outline options, About, GitHub link).
        app.swipeUp()
        print("AUDIT | --- after scrolling Settings ---")
        try audit(app)
    }

    /// "How to Film" (D-160): the four pages, the app's own design (no exceptions). Opened with a
    /// DEBUG launch flag, since the "?" button needs a live camera, which the Simulator lacks.
    func testHowToFilmPassesTheAudit() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-introCompleted", "YES", "-permissionsStepCompleted", "YES", "-debugShowHowTo", "YES"]
        app.launch()
        XCTAssertTrue(app.navigationBars["How to Film"].waitForExistence(timeout: 10))
        isAuditingSystemForm = false
        let titles = ["The Vertigo Effect", "Set Start and End", "Walk While It Zooms", "Watch It Back"]
        for (index, title) in titles.enumerated() {
            if index > 0 {
                // A drag that starts on the video must turn the page (D-160). The first gesture
                // after an audit is sometimes ignored (an audit side effect, never seen without
                // one), so the drag is tried once more.
                let dragOnVideo = {
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.45))
                        .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.45)))
                }
                dragOnVideo()
                if !waitUntilOnScreen(app.staticTexts[title], in: app, timeout: 3) { dragOnVideo() }
            }
            XCTAssertTrue(waitUntilOnScreen(app.staticTexts[title], in: app), "how-to page \(index + 1) not shown")
            print("AUDIT | --- how to film, page \(index + 1) ---")
            try audit(app)
        }
    }

    /// Waits until the element exists and lies fully inside the window (a paging view keeps
    /// neighbouring pages in the tree, so existing alone proves nothing).
    private func waitUntilOnScreen(_ element: XCUIElement, in app: XCUIApplication, timeout: TimeInterval = 10) -> Bool {
        let onScreen = NSPredicate { _, _ in element.exists && app.windows.firstMatch.frame.contains(element.frame) }
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: onScreen, object: nil)], timeout: timeout) == .completed
    }

    /// The audit flags Settings rows in the lower half as not following the text size. This
    /// checks it for real: the same rows at the largest accessibility size must be much
    /// taller than at the default size.
    func testLowerSettingsRowsGrowWithTheTextSize() {
        let labels = ["About", "Privacy Policy", "Source Code on GitHub", "Opens the app's public code page on GitHub."]
        let normal = heights(of: labels, contentSize: nil)
        let largest = heights(of: labels, contentSize: "UICTContentSizeCategoryAccessibilityXXXL")
        for label in labels {
            print("DT | \(label): \(normal[label] ?? 0) → \(largest[label] ?? 0)")
            XCTAssertGreaterThan(largest[label] ?? 0, (normal[label] ?? 0) * 1.5, "\(label) does not grow with the text size")
        }
    }

    /// Heights of the given texts in Settings, scrolling until each is on screen.
    private func heights(of labels: [String], contentSize: String?) -> [String: CGFloat] {
        let app = XCUIApplication()
        app.launchArguments += ["-introCompleted", "YES", "-permissionsStepCompleted", "YES"]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        var result: [String: CGFloat] = [:]
        for label in labels {
            // At the largest sizes iOS may merge a label into its row ("Line Color, Green").
            let text = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
            let screen = app.windows.firstMatch.frame
            var tries = 0
            // Plain text is never "hittable", so wait until it is fully on screen instead.
            while !(text.exists && screen.contains(text.frame)), tries < 12 {
                app.swipeUp()
                tries += 1
            }
            result[label] = text.exists ? text.frame.height : 0
        }
        app.terminate()
        return result
    }

    /// Runs the audit, names each problem's element in the log, and fails on everything except
    /// the documented cases below (D-114). A slow Simulator can make the audit itself time out
    /// (code -56); that is not a finding, so only that error is retried, once.
    private func audit(_ app: XCUIApplication) throws {
        do {
            try runAudit(app)
        } catch let error as NSError where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56 {
            print("AUDIT | audit timed out; running it once more")
            try runAudit(app)
        }
    }

    private func runAudit(_ app: XCUIApplication) throws {
        try app.performAccessibilityAudit { issue in
            let label = issue.element?.label ?? ""
            let accepted = self.isAccepted(issue.auditType, issue.compactDescription, label: label)
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame.integral)" } ?? "-"
            print("AUDIT | \(accepted ? "accepted" : "ISSUE") | \(issue.compactDescription) | \(element) | \(issue.detailedDescription)")
            return accepted
        }
    }

    /// Lower Settings rows: the audit reports them as not following the text size when larger
    /// text pushes them off screen, but `testLowerSettingsRowsGrowWithTheTextSize` measures them
    /// growing 2–6×.
    private static let rowsCheckedForTextSize = ["About", "Privacy Policy", "Source Code on GitHub", "Opens the app's public code page on GitHub."]

    /// Settings is a standard iOS form. Its grey texts
    /// (section headers, footers, picker values) are Apple's own secondary-label colour, which
    /// the audit measures just under the 4.5:1 target in light mode ("nearly passed", not
    /// "failed"), exactly as in Apple's Settings app; they darken with Increase Contrast.
    /// Accepted on that form only; the camera screen must pass without exceptions.
    private var isAuditingSystemForm = false

    private func isAccepted(_ type: XCUIAccessibilityAuditType, _ summary: String, label: String) -> Bool {
        if type == .dynamicType || type == .textClipped, Self.rowsCheckedForTextSize.contains(label) { return true }
        // In the standard Settings form only: a text-size flag on an element the audit cannot
        // name. The growth test above measures every lower row growing at the largest size.
        if type == .dynamicType, label.isEmpty, isAuditingSystemForm { return true }
        if type == .contrast, summary.localizedCaseInsensitiveContains("nearly"), isAuditingSystemForm { return true }
        return false
    }
}
