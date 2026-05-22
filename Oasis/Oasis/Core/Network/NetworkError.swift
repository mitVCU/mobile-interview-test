import Foundation

/// Surface error type returned from the networking layer. Five cases let the
/// UI render differentiated copy (e.g. "Check your connection" vs. "Server is
/// having issues") without inspecting underlying `URLError`/`DecodingError`s.
enum NetworkError: Error, Equatable, Sendable {
    case noConnectivity
    case clientError(statusCode: Int)
    case serverError(statusCode: Int)
    case invalidResponse
    case decodingFailed(String)
}
