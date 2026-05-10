import Foundation

/// `URLProtocol` subclass that intercepts every request issued by a
/// `URLSession` configured with it as the only protocol class. Tests stage a
/// canned response (or thrown error) via the static `stub*` helpers; the
/// `URLSessionHTTPClient` exercises its real validation codepath against that
/// staged response, with no real network I/O.
///
/// Reset between tests via `MockURLProtocol.reset()` in `tearDown`.
final class MockURLProtocol: URLProtocol {

    typealias RequestHandler = (URLRequest) throws -> (URLResponse, Data)

    static var requestHandler: RequestHandler?
    static var capturedRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.capturedRequest = request
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    // MARK: - Test stubbing helpers

    static func stub(url: URL, statusCode: Int, data: Data = Data()) {
        requestHandler = { _ in
            let response = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, data)
        }
    }

    static func stubNonHTTPResponse(url: URL, data: Data = Data()) {
        requestHandler = { _ in
            let response = URLResponse(
                url: url,
                mimeType: nil,
                expectedContentLength: 0,
                textEncodingName: nil
            )
            return (response, data)
        }
    }

    static func stubError(_ error: Error) {
        requestHandler = { _ in throw error }
    }

    static func reset() {
        requestHandler = nil
        capturedRequest = nil
    }
}
