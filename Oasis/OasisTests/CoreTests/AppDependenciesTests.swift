import XCTest
@testable import Oasis

final class AppDependenciesTests: XCTestCase {

    func test_live_providesHTTPClient() {
        XCTAssertNotNil(AppDependencies.live.httpClient as Any?)
    }

    func test_live_providesPlacesRepository() {
        XCTAssertNotNil(AppDependencies.live.placesRepository as Any?)
    }

    func test_live_providesHotelsRepository() {
        XCTAssertNotNil(AppDependencies.live.hotelsRepository as Any?)
    }

    func test_live_providesSearchPlacesUseCase() {
        XCTAssertNotNil(AppDependencies.live.searchPlacesUseCase as Any?)
    }

    func test_live_providesFetchHotelsUseCase() {
        XCTAssertNotNil(AppDependencies.live.fetchHotelsUseCase as Any?)
    }

    func test_live_returnsSameInstance() {
        // The composition root is computed once and reused — verifies the
        // `static let` doesn't accidentally get recomputed per access.
        let first = AppDependencies.live
        let second = AppDependencies.live
        XCTAssertTrue(first.httpClient as AnyObject === second.httpClient as AnyObject)
    }
}
