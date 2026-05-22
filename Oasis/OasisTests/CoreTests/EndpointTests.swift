import XCTest
@testable import Oasis

/// Pure value-type tests of the URL/method/body assembly. No networking,
/// no decoder, no repositories — just `Endpoint.urlRequest`.
final class EndpointTests: XCTestCase {

    // MARK: - Autocomplete (GET)

    func test_autocompletePlaces_buildsCorrectURL() {
        let request = Endpoint
            .autocompletePlaces(terms: "Newport", limit: 10, offset: 0)
            .urlRequest

        XCTAssertEqual(
            request.url?.absoluteString,
            "https://staging-app.resortpass.com/api/search/places/autocomplete?terms=Newport&limit=10&offset=0"
        )
    }

    func test_autocompletePlaces_isGETMethod() {
        let request = Endpoint
            .autocompletePlaces(terms: "x", limit: 10, offset: 0)
            .urlRequest
        XCTAssertEqual(request.httpMethod, "GET")
    }

    func test_autocompletePlaces_hasNoBody() {
        let request = Endpoint
            .autocompletePlaces(terms: "x", limit: 10, offset: 0)
            .urlRequest
        XCTAssertNil(request.httpBody)
    }

    func test_autocompletePlaces_hasNoContentTypeHeader() {
        // GET requests shouldn't carry a Content-Type — the body branch in
        // `urlRequest` only sets it when there's a body to describe.
        let request = Endpoint
            .autocompletePlaces(terms: "x", limit: 10, offset: 0)
            .urlRequest
        XCTAssertNil(request.value(forHTTPHeaderField: "Content-Type"))
    }

    func test_autocompletePlaces_percentEncodesTerms() {
        let request = Endpoint
            .autocompletePlaces(terms: "New York", limit: 10, offset: 0)
            .urlRequest
        XCTAssertEqual(request.url?.query, "terms=New%20York&limit=10&offset=0")
    }

    func test_autocompletePlaces_passesLimitAndOffsetThrough() {
        let request = Endpoint
            .autocompletePlaces(terms: "x", limit: 25, offset: 50)
            .urlRequest
        let query = request.url?.query ?? ""
        XCTAssertTrue(query.contains("limit=25"))
        XCTAssertTrue(query.contains("offset=50"))
    }

    // MARK: - Hotels (POST)

    func test_fetchHotels_buildsCorrectURL() {
        let request = Endpoint
            .fetchHotels(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)
            .urlRequest

        XCTAssertEqual(
            request.url?.absoluteString,
            "https://staging-app.resortpass.com/api/search/algolia_hotels_v7"
        )
    }

    func test_fetchHotels_isPOSTMethod() {
        let request = Endpoint
            .fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)
            .urlRequest
        XCTAssertEqual(request.httpMethod, "POST")
    }

    func test_fetchHotels_setsContentTypeHeader() {
        let request = Endpoint
            .fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)
            .urlRequest
        XCTAssertEqual(
            request.value(forHTTPHeaderField: "Content-Type"),
            "application/json"
        )
    }

    func test_fetchHotels_encodesBody() throws {
        let request = Endpoint
            .fetchHotels(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)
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
