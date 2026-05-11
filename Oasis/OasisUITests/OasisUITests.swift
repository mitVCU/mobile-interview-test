import XCTest

/// UI tests for the critical user paths only.
///
/// The app's `APIClient` is swapped for an in-memory stub via the
/// `-uiTestStub <scenario>` launch argument (see `OasisApp.makeDependencies()`),
/// so these tests are fully offline and deterministic.
@MainActor
final class OasisUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Happy path: type a search term → place row appears → tap row →
    /// hotel card appears on the hotels screen. This single test covers
    /// the entire flow the app exists to demonstrate.
    func test_searchAndTapResult_navigatesToHotels() {
        let app = launch(scenario: "success")

        let searchField = app.textFields["search.field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("Newport")

        let row = app.buttons["place.row.236"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let hotelName = app.staticTexts["TWA Hotel"]
        XCTAssertTrue(hotelName.waitForExistence(timeout: 5))
    }

    /// Search returns no rows → the empty-state placeholder is visible.
    func test_search_emptyResults_showsEmptyState() {
        let app = launch(scenario: "empty")

        let searchField = app.textFields["search.field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("zzz")

        let emptyState = app.otherElements["search.empty"]
        XCTAssertTrue(emptyState.waitForExistence(timeout: 5))
    }

    /// Search call fails → error state is rendered (with retry control).
    func test_search_failure_showsErrorState() {
        let app = launch(scenario: "error")

        let searchField = app.textFields["search.field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("Newport")

        let errorState = app.otherElements["search.error"]
        XCTAssertTrue(errorState.waitForExistence(timeout: 5))
    }

    // MARK: - Helpers

    private func launch(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestStub", scenario]
        app.launch()
        return app
    }
}
