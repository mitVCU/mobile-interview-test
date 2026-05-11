import XCTest

/// Verifies the app launches cleanly in the success scenario and reaches a
/// rendered idle state. Captures a screenshot for review.
@MainActor
final class OasisUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool { true }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunch() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestStub", "success"]
        app.launch()

        XCTAssertTrue(app.textFields["search.field"].waitForExistence(timeout: 5))

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
