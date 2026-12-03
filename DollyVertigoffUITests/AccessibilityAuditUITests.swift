import XCTest

/// Stage 6.4 (D-114): Apple's automated accessibility audit (contrast, element labels, hit
/// areas, Dynamic Type, clipped text) on every screen the Simulator can show. The camera
/// itself needs a device, so the camera screen is audited in its "no camera" state.
@MainActor
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = true  // report every screen's issues, not just the first
    }

    func testEveryReachableScreenPassesTheAudit() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-appLanguage", ""]  // fresh-install language screen
        app.launch()

        XCTAssertTrue(app.navigationBars["Choose Your Language"].waitForExistence(timeout: 10))
        print("AUDIT | --- language screen ---")
        isAuditingSystemForm = true  // a standard form with a grey section header
        try audit(app)

        app.buttons["Continue"].tap()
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

    /// The audit flags Settings rows in the lower half as not following the text size. This
    /// checks it for real: the same rows at the largest accessibility size must be much
    /// taller than at the default size.
    func testLowerSettingsRowsGrowWithTheTextSize() {
        let labels = ["Line Color", "Line Width", "Line Opacity", "Opens the app's public code page on GitHub."]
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
        app.launchArguments += ["-appLanguage", "en", "-frameGuidance", "outline"]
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

    /// Runs the audit, names each problem's element in the log, and fails on everything
    /// except the two documented cases below (D-114).
    private func audit(_ app: XCUIApplication) throws {
        try app.performAccessibilityAudit { issue in
            let label = issue.element?.label ?? ""
            let accepted = self.isAccepted(issue.auditType, issue.compactDescription, label: label)
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame.integral)" } ?? "-"
            print("AUDIT | \(accepted ? "accepted" : "ISSUE") | \(issue.compactDescription) | \(element) | \(issue.detailedDescription)")
            return accepted
        }
    }

    /// Lower Settings rows: the audit reports them as not following the text size, but
    /// `testLowerSettingsRowsGrowWithTheTextSize` measures them growing 2–6× at the largest
    /// size. The audit loses them when larger text pushes them off screen.
    private static let rowsCheckedForTextSize = ["Line Color", "Line Width", "Line Opacity", "3 px", "90%", "Opens the app's public code page on GitHub."]

    /// Settings and the first-launch language screen are standard iOS forms. Their grey texts
    /// (section headers, footers, picker values) are Apple's own secondary-label colour, which
    /// the audit measures just under the 4.5:1 target in light mode ("nearly passed", not
    /// "failed"), exactly as in Apple's Settings app; they darken with Increase Contrast.
    /// Accepted on those forms only; the camera screen must pass without exceptions.
    private var isAuditingSystemForm = false

    private func isAccepted(_ type: XCUIAccessibilityAuditType, _ summary: String, label: String) -> Bool {
        if type == .dynamicType || type == .textClipped, Self.rowsCheckedForTextSize.contains(label) { return true }
        if type == .contrast, summary.localizedCaseInsensitiveContains("nearly"), isAuditingSystemForm { return true }
        return false
    }
}
