import Foundation

/// Type-safe descriptor for every Search-feature HTTP request.
///
/// Each case carries its parameters as associated values; the rest of the
/// request shape (host, path, method, query items) is computed via `switch`.
/// A single `urlRequest` getter assembles the fully-formed `URLRequest` —
/// repositories never touch `URLComponents` directly.
enum SearchEndpoint {
    case autocomplete(terms: String, limit: Int, offset: Int)

    private var scheme: String { "https" }
    private var host: String   { "staging-app.resortpass.com" }

    private var path: String {
        switch self {
        case .autocomplete: return "/api/search/places/autocomplete"
        }
    }

    private var method: HTTPMethod {
        switch self {
        case .autocomplete: return .get
        }
    }

    private var queryItems: [URLQueryItem]? {
        switch self {
        case .autocomplete(let terms, let limit, let offset):
            return [
                URLQueryItem(name: "terms",  value: terms),
                URLQueryItem(name: "limit",  value: String(limit)),
                URLQueryItem(name: "offset", value: String(offset))
            ]
        }
    }

    private var body: Data? { nil }

    var urlRequest: URLRequest {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = path
        components.queryItems = queryItems
        guard let url = components.url else {
            preconditionFailure("Invalid URL components for \(self)")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        return request
    }
}
