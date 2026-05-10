import XCTest
@testable import Oasis

final class URLSessionHTTPClientTests: XCTestCase {

    private var sut: URLSessionHTTPClient!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        sut = URLSessionHTTPClient(session: URLSession(configuration: config))
    }

    override func tearDown() {
        MockURLProtocol.reset()
        sut = nil
        super.tearDown()
    }

    // MARK: - Happy path

    func test_send_deliversDataOnHTTP200() async throws {
        let url = URL(string: "https://example.com/resource")!
        let expected = Data(#"{"hello":"world"}"#.utf8)
        MockURLProtocol.stub(url: url, statusCode: 200, data: expected)

        let actual = try await sut.send(URLRequest(url: url))

        XCTAssertEqual(actual, expected)
    }

    func test_send_passesURLRequestThrough() async throws {
        let url = URL(string: "https://example.com/path?q=1")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        MockURLProtocol.stub(url: url, statusCode: 200)

        _ = try await sut.send(request)

        let captured = MockURLProtocol.capturedRequest
        XCTAssertEqual(captured?.httpMethod, "POST")
        XCTAssertEqual(captured?.url, url)
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    // MARK: - 4xx / 5xx mapping

    func test_send_throwsClientErrorOn4xx() async {
        let url = URL(string: "https://example.com")!
        MockURLProtocol.stub(url: url, statusCode: 404)

        await assertThrows(NetworkError.clientError(statusCode: 404)) {
            _ = try await self.sut.send(URLRequest(url: url))
        }
    }

    func test_send_throwsServerErrorOn5xx() async {
        let url = URL(string: "https://example.com")!
        MockURLProtocol.stub(url: url, statusCode: 503)

        await assertThrows(NetworkError.serverError(statusCode: 503)) {
            _ = try await self.sut.send(URLRequest(url: url))
        }
    }

    // MARK: - URLError → noConnectivity

    func test_send_throwsNoConnectivityOnURLError() async {
        let url = URL(string: "https://example.com")!
        MockURLProtocol.stubError(URLError(.notConnectedToInternet))

        await assertThrows(NetworkError.noConnectivity) {
            _ = try await self.sut.send(URLRequest(url: url))
        }
    }

    // MARK: - Invalid response shapes

    func test_send_throwsInvalidResponseOnNonHTTPResponse() async {
        let url = URL(string: "https://example.com")!
        MockURLProtocol.stubNonHTTPResponse(url: url)

        await assertThrows(NetworkError.invalidResponse) {
            _ = try await self.sut.send(URLRequest(url: url))
        }
    }

    func test_send_throwsInvalidResponseOnUnexpectedStatus() async {
        // 100 (Continue) and 304 (Not Modified) sit outside the 200–599 ranges
        // we explicitly handle. Anything else falls through to `.invalidResponse`.
        let url = URL(string: "https://example.com")!
        MockURLProtocol.stub(url: url, statusCode: 999)

        await assertThrows(NetworkError.invalidResponse) {
            _ = try await self.sut.send(URLRequest(url: url))
        }
    }

    // MARK: - NetworkError equatability

    func test_networkError_equatable() {
        XCTAssertEqual(NetworkError.noConnectivity, .noConnectivity)
        XCTAssertEqual(NetworkError.invalidResponse, .invalidResponse)
        XCTAssertEqual(NetworkError.clientError(statusCode: 404), .clientError(statusCode: 404))
        XCTAssertNotEqual(NetworkError.clientError(statusCode: 404), .clientError(statusCode: 401))
        XCTAssertNotEqual(NetworkError.clientError(statusCode: 500), .serverError(statusCode: 500))
        XCTAssertEqual(NetworkError.decodingFailed("a"), .decodingFailed("a"))
        XCTAssertNotEqual(NetworkError.decodingFailed("a"), .decodingFailed("b"))
    }

    // MARK: - Helper

    private func assertThrows<E: Error & Equatable>(
        _ expected: E,
        file: StaticString = #file,
        line: UInt = #line,
        when work: () async throws -> Void
    ) async {
        do {
            try await work()
            XCTFail("Expected to throw \(expected), but no error was thrown", file: file, line: line)
        } catch let error as E {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Expected \(expected), got \(error)", file: file, line: line)
        }
    }
}
