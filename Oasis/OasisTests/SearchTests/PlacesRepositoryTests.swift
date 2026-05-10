import XCTest
@testable import Oasis

final class PlacesRepositoryTests: XCTestCase {

    private var client: MockHTTPClient!
    private var sut: RemotePlacesRepository!

    override func setUp() {
        super.setUp()
        client = MockHTTPClient()
        sut = RemotePlacesRepository(client: client)
    }

    override func tearDown() {
        client = nil
        sut = nil
        super.tearDown()
    }

    func test_search_sendsCorrectURLRequest() async throws {
        client.result = .success(PlaceFixtures.validArrayData)

        _ = try await sut.search(terms: "Newport", limit: 10, offset: 0)

        let expected = SearchEndpoint
            .autocomplete(terms: "Newport", limit: 10, offset: 0)
            .urlRequest
        XCTAssertEqual(client.capturedRequest?.url, expected.url)
        XCTAssertEqual(client.capturedRequest?.httpMethod, "GET")
    }

    func test_search_returnsDecodedPlacesOnSuccess() async throws {
        client.result = .success(PlaceFixtures.validArrayData)

        let places = try await sut.search(terms: "Newport", limit: 10, offset: 0)

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places.first?.id, 236)
        XCTAssertEqual(places.first?.cityName, "Newport Beach")
    }

    func test_search_returnsEmptyArrayWhenAPIReturnsEmpty() async throws {
        client.result = .success(Data("[]".utf8))

        let places = try await sut.search(terms: "xyz", limit: 10, offset: 0)

        XCTAssertEqual(places, [])
    }

    func test_search_skipsBadRowsAndReturnsValidOnes() async throws {
        // Middle entry is missing the required `id` — lossy array decoding
        // should drop it but keep the surrounding valid entries.
        let json = #"""
        [
            \#(PlaceFixtures.validJSON),
            { "name": "no id", "type": "city", "city_name": "no id", "latitude": 1.0, "longitude": 2.0 },
            { "id": 999, "name": "Other", "type": "city", "city_name": "Other", "latitude": 3.0, "longitude": 4.0 }
        ]
        """#
        client.result = .success(Data(json.utf8))

        let places = try await sut.search(terms: "x", limit: 10, offset: 0)

        XCTAssertEqual(places.count, 2)
        XCTAssertEqual(places.map(\.id), [236, 999])
    }

    func test_search_filtersOutPlacesWithNullCoordinates() async throws {
        // Two entries: first has coords, second has null lat. The second
        // would lead to a broken hotels screen on tap, so the repository
        // drops it before returning.
        let json = #"""
        [
            \#(PlaceFixtures.validJSON),
            {
                "id": 999,
                "name": "Aliasville",
                "type": "alias",
                "city_name": "Aliasville",
                "latitude": null,
                "longitude": null
            }
        ]
        """#
        client.result = .success(Data(json.utf8))

        let places = try await sut.search(terms: "x", limit: 10, offset: 0)

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places.first?.id, 236)
    }

    func test_search_propagatesNetworkErrorFromClient() async {
        client.result = .failure(NetworkError.noConnectivity)

        do {
            _ = try await sut.search(terms: "x", limit: 10, offset: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .noConnectivity)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_search_propagatesServerErrorUnchanged() async {
        client.result = .failure(NetworkError.serverError(statusCode: 503))

        do {
            _ = try await sut.search(terms: "x", limit: 10, offset: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .serverError(statusCode: 503))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_search_throwsDecodingFailedOnMalformedJSON() async {
        client.result = .success(Data("not valid json".utf8))

        do {
            _ = try await sut.search(terms: "x", limit: 10, offset: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            if case .decodingFailed = error {
                // expected
            } else {
                XCTFail("Expected .decodingFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
