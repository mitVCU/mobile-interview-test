import XCTest
@testable import Oasis

/// End-to-end test of `URLSessionAPIClient`: status-code → `NetworkError`
/// mapping, decoding, and lossy-array behavior. Uses `MockURLProtocol` so
/// the real `URLSession` codepath runs without hitting the network.
final class URLSessionAPIClientTests: XCTestCase {

    private var sut: URLSessionAPIClient!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        sut = URLSessionAPIClient(session: URLSession(configuration: config))
    }

    override func tearDown() {
        MockURLProtocol.reset()
        sut = nil
        super.tearDown()
    }

    // MARK: - Decoding through `send`

    func test_send_returnsDecodedValueOnHTTP200() async throws {
        MockURLProtocol.requestHandler = { _ in
            (Self.okResponse(), HotelFixtures.validResponseData)
        }

        let response = try await sut.send(
            .fetchHotels(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0),
            as: HotelsResponse.self
        )

        XCTAssertEqual(response.total, 164)
        XCTAssertEqual(response.hotels.first?.id, 1990)
    }

    func test_send_sendsCorrectURLRequest() async throws {
        MockURLProtocol.requestHandler = { _ in
            (Self.okResponse(), HotelFixtures.validResponseData)
        }

        _ = try await sut.send(
            .fetchHotels(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0),
            as: HotelsResponse.self
        )

        let captured = MockURLProtocol.capturedRequest
        XCTAssertEqual(captured?.httpMethod, "POST")
        XCTAssertEqual(captured?.url?.path, "/api/search/algolia_hotels_v7")
    }

    func test_send_throwsDecodingFailedOnMalformedBody() async {
        MockURLProtocol.requestHandler = { _ in
            (Self.okResponse(), Data("not json".utf8))
        }

        await assertThrowsDecodingFailed {
            _ = try await self.sut.send(
                .fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    // MARK: - Lossy array

    func test_sendLossyArray_decodesAllValidRows() async throws {
        MockURLProtocol.requestHandler = { _ in
            (Self.okResponse(), PlaceFixtures.validArrayData)
        }

        let places = try await sut.sendLossyArray(
            .autocompletePlaces(terms: "Newport", limit: 10, offset: 0),
            of: Place.self
        )

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places.first?.id, 236)
    }

    func test_sendLossyArray_skipsBadRows() async throws {
        // First row valid; second is missing required `id` → dropped silently.
        let json = #"""
        [
            \#(PlaceFixtures.validJSON),
            { "name": "no id", "type": "city", "city_name": "no id",
              "latitude": 1.0, "longitude": 2.0 }
        ]
        """#
        MockURLProtocol.requestHandler = { _ in
            (Self.okResponse(), Data(json.utf8))
        }

        let places = try await sut.sendLossyArray(
            .autocompletePlaces(terms: "x", limit: 10, offset: 0),
            of: Place.self
        )

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places.first?.id, 236)
    }

    // MARK: - Status-code mapping

    func test_send_mapsURLErrorToNoConnectivity() async {
        MockURLProtocol.stubError(URLError(.notConnectedToInternet))

        await assertThrows(NetworkError.noConnectivity) {
            _ = try await self.sut.send(
                .fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    func test_send_maps4xxToClientError() async {
        MockURLProtocol.stub(url: Self.fakeURL, statusCode: 404)

        await assertThrows(NetworkError.clientError(statusCode: 404)) {
            _ = try await self.sut.send(
                .autocompletePlaces(terms: "x", limit: 10, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    func test_send_maps5xxToServerError() async {
        MockURLProtocol.stub(url: Self.fakeURL, statusCode: 503)

        await assertThrows(NetworkError.serverError(statusCode: 503)) {
            _ = try await self.sut.send(
                .autocompletePlaces(terms: "x", limit: 10, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    func test_send_mapsNonHTTPResponseToInvalidResponse() async {
        MockURLProtocol.stubNonHTTPResponse(url: Self.fakeURL)

        await assertThrows(NetworkError.invalidResponse) {
            _ = try await self.sut.send(
                .autocompletePlaces(terms: "x", limit: 10, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    func test_send_mapsUnexpectedStatusToInvalidResponse() async {
        MockURLProtocol.stub(url: Self.fakeURL, statusCode: 999)

        await assertThrows(NetworkError.invalidResponse) {
            _ = try await self.sut.send(
                .autocompletePlaces(terms: "x", limit: 10, offset: 0),
                as: HotelsResponse.self
            )
        }
    }

    // MARK: - Helpers

    private static let fakeURL = URL(string: "https://staging-app.resortpass.com/")!

    private static func okResponse() -> HTTPURLResponse {
        HTTPURLResponse(url: fakeURL, statusCode: 200, httpVersion: nil, headerFields: nil)!
    }

    private func assertThrows<E: Error & Equatable>(
        _ expected: E,
        file: StaticString = #file,
        line: UInt = #line,
        when work: () async throws -> Void
    ) async {
        do {
            try await work()
            XCTFail("Expected to throw \(expected)", file: file, line: line)
        } catch let error as E {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Expected \(expected), got \(error)", file: file, line: line)
        }
    }

    private func assertThrowsDecodingFailed(
        file: StaticString = #file,
        line: UInt = #line,
        when work: () async throws -> Void
    ) async {
        do {
            try await work()
            XCTFail("Expected to throw .decodingFailed", file: file, line: line)
        } catch let error as NetworkError {
            if case .decodingFailed = error { /* ok */ } else {
                XCTFail("Expected .decodingFailed, got \(error)", file: file, line: line)
            }
        } catch {
            XCTFail("Expected NetworkError.decodingFailed, got \(error)", file: file, line: line)
        }
    }
}
