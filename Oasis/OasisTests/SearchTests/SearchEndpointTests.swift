import XCTest
@testable import Oasis

final class SearchEndpointTests: XCTestCase {

    func test_autocomplete_buildsCorrectURL() {
        let request = SearchEndpoint
            .autocomplete(terms: "Newport", limit: 10, offset: 0)
            .urlRequest

        XCTAssertEqual(
            request.url?.absoluteString,
            "https://staging-app.resortpass.com/api/search/places/autocomplete?terms=Newport&limit=10&offset=0"
        )
    }

    func test_autocomplete_isGETMethod() {
        let request = SearchEndpoint
            .autocomplete(terms: "x", limit: 10, offset: 0)
            .urlRequest
        XCTAssertEqual(request.httpMethod, "GET")
    }

    func test_autocomplete_hasNoBody() {
        let request = SearchEndpoint
            .autocomplete(terms: "x", limit: 10, offset: 0)
            .urlRequest
        XCTAssertNil(request.httpBody)
    }

    func test_autocomplete_percentEncodesTerms() {
        let request = SearchEndpoint
            .autocomplete(terms: "New York", limit: 10, offset: 0)
            .urlRequest
        // URLQueryItem encodes spaces as `%20` (RFC 3986 unreserved subset).
        XCTAssertEqual(
            request.url?.query,
            "terms=New%20York&limit=10&offset=0"
        )
    }

    func test_autocomplete_passesLimitAndOffsetThrough() {
        let request = SearchEndpoint
            .autocomplete(terms: "x", limit: 25, offset: 50)
            .urlRequest
        let query = request.url?.query ?? ""
        XCTAssertTrue(query.contains("limit=25"))
        XCTAssertTrue(query.contains("offset=50"))
    }
}
