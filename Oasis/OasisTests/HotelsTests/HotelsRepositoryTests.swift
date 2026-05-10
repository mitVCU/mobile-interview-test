import XCTest
@testable import Oasis

final class HotelsRepositoryTests: XCTestCase {

    private var client: MockHTTPClient!
    private var sut: RemoteHotelsRepository!

    override func setUp() {
        super.setUp()
        client = MockHTTPClient()
        sut = RemoteHotelsRepository(client: client)
    }

    override func tearDown() {
        client = nil
        sut = nil
        super.tearDown()
    }

    func test_fetch_sendsCorrectURLRequest() async throws {
        client.result = .success(HotelFixtures.validResponseData)

        _ = try await sut.fetchHotels(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)

        let expected = HotelsEndpoint
            .search(latitude: 40.757, longitude: -73.736, limit: 30, offset: 0)
            .urlRequest
        XCTAssertEqual(client.capturedRequest?.url, expected.url)
        XCTAssertEqual(client.capturedRequest?.httpMethod, "POST")
        XCTAssertEqual(
            client.capturedRequest?.value(forHTTPHeaderField: "Content-Type"),
            "application/json"
        )
    }

    func test_fetch_returnsDecodedHotelsOnSuccess() async throws {
        client.result = .success(HotelFixtures.validResponseData)

        let hotels = try await sut.fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)

        XCTAssertEqual(hotels.count, 1)
        XCTAssertEqual(hotels.first?.id, 1990)
        XCTAssertEqual(hotels.first?.name, "TWA Hotel")
    }

    func test_fetch_skipsBadHotelsAndReturnsValidOnes() async throws {
        // Inject one well-formed and one structurally broken hotel into the
        // envelope. Lossy decoding should keep the valid one.
        let json = """
        {
            "total": 2,
            "hotels": [
                \(HotelFixtures.validJSON),
                { "id": 12345 }
            ]
        }
        """
        client.result = .success(Data(json.utf8))

        let hotels = try await sut.fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)

        XCTAssertEqual(hotels.count, 1)
        XCTAssertEqual(hotels.first?.id, 1990)
    }

    func test_fetch_returnsEmptyArrayWhenAPIReturnsNoHotels() async throws {
        let emptyResponse = #"{"total": 0, "hotels": []}"#
        client.result = .success(Data(emptyResponse.utf8))

        let hotels = try await sut.fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)

        XCTAssertEqual(hotels, [])
    }

    func test_fetch_propagatesNetworkErrorFromClient() async {
        client.result = .failure(NetworkError.serverError(statusCode: 500))

        do {
            _ = try await sut.fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .serverError(statusCode: 500))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_fetch_throwsDecodingFailedOnMalformedJSON() async {
        client.result = .success(Data("not json".utf8))

        do {
            _ = try await sut.fetchHotels(latitude: 0, longitude: 0, limit: 30, offset: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            if case .decodingFailed = error { /* ok */ } else {
                XCTFail("Expected .decodingFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
