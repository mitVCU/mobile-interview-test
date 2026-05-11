import Foundation

/// HTTP verbs used by the app's endpoints. Backed by `String` so the raw value
/// drops directly into `URLRequest.httpMethod`.
enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
}
