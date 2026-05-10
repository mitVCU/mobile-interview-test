import XCTest
@testable import Oasis

final class HotelsEndpointTests: XCTestCase {

    func test_search_buildsCorrectURL() {
        let request = HotelsEndpoint
            .search(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)
            .urlRequest

        XCTAssertEqual(
            request.url?.absoluteString,
            "https://staging-app.resortpass.com/api/search/algolia_hotels_v7"
        )
    }

    func test_search_isPOSTMethod() {
        let request = HotelsEndpoint
            .search(latitude: 0, longitude: 0, limit: 30, offset: 0)
            .urlRequest
        XCTAssertEqual(request.httpMethod, "POST")
    }

    func test_search_setsContentTypeHeader() {
        let request = HotelsEndpoint
            .search(latitude: 0, longitude: 0, limit: 30, offset: 0)
            .urlRequest
        XCTAssertEqual(
            request.value(forHTTPHeaderField: "Content-Type"),
            "application/json"
        )
    }

    func test_search_encodesBody() throws {
        let request = HotelsEndpoint
            .search(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)
            .urlRequest

        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: body) as? [String: Any])

        let location = try XCTUnwrap(json["location"] as? [String: Any])
        XCTAssertEqual(location["latitude"] as? Double, 40.757)
        XCTAssertEqual(location["longitude"] as? Double, -73.736)
        XCTAssertEqual(json["limit"] as? Int, 30)
        XCTAssertEqual(json["offset"] as? Int, 0)
    }
}
