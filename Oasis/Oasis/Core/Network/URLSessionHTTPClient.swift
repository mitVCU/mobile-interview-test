import Foundation

/// Production `HTTPClient` backed by `URLSession`.
///
/// Maps the raw transport outcome onto the app's `NetworkError` cases:
///   - `URLError` (no connection, timed out, host unreachable, …) → `.noConnectivity`
///   - non-`HTTPURLResponse` responses → `.invalidResponse`
///   - 2xx status → returns the body bytes
///   - 4xx status → `.clientError(statusCode:)`
///   - 5xx status → `.serverError(statusCode:)`
///   - any other status → `.invalidResponse`
final class URLSessionHTTPClient: HTTPClient {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func send(_ request: URLRequest) async throws -> Data {
        // [DEBUG] Remove after diagnosing hotels-screen error.
        print("[DEBUG][HTTP] →", request.httpMethod ?? "?", request.url?.absoluteString ?? "?")
        if let body = request.httpBody, let json = String(data: body, encoding: .utf8) {
            print("[DEBUG][HTTP] body:", json)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            print("[DEBUG][HTTP] URLError:", urlError.code.rawValue, urlError.localizedDescription)
            throw NetworkError.noConnectivity
        }

        guard let http = response as? HTTPURLResponse else {
            print("[DEBUG][HTTP] Non-HTTP response")
            throw NetworkError.invalidResponse
        }

        print("[DEBUG][HTTP] ←", http.statusCode, "bytes:", data.count)

        switch http.statusCode {
        case 200..<300:
            return data
        case 400..<500:
            print("[DEBUG][HTTP] 4xx body:", String(data: data, encoding: .utf8)?.prefix(500) ?? "<no body>")
            throw NetworkError.clientError(statusCode: http.statusCode)
        case 500..<600:
            print("[DEBUG][HTTP] 5xx body:", String(data: data, encoding: .utf8)?.prefix(500) ?? "<no body>")
            throw NetworkError.serverError(statusCode: http.statusCode)
        default:
            throw NetworkError.invalidResponse
        }
    }
}
