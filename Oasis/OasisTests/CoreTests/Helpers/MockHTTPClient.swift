import Foundation
@testable import Oasis

/// `HTTPClient` test double. Captures the most recent `URLRequest` and
/// returns whatever the test stages via `result`. Tests assert against
/// `capturedRequest` to verify endpoints + headers + body, without standing
/// up a real `URLSession`.
final class MockHTTPClient: HTTPClient {

    private(set) var capturedRequest: URLRequest?
    private(set) var sendCallCount = 0
    var result: Result<Data, Error> = .success(Data())

    func send(_ request: URLRequest) async throws -> Data {
        capturedRequest = request
        sendCallCount += 1
        return try result.get()
    }
}
