import Foundation

/// Type-safe descriptor for every Hotels-feature HTTP request. Matches the
/// shape of `SearchEndpoint` for consistency, but emits a POST with a JSON body.
enum HotelsEndpoint {
    case search(latitude: Double, longitude: Double, limit: Int, offset: Int)

    private var scheme: String { "https" }
    private var host: String   { "staging-app.resortpass.com" }
    private var path: String   { "/api/search/algolia_hotels_v7" }
    private var method: HTTPMethod { .post }
    private var queryItems: [URLQueryItem]? { nil }

    private var body: Data? {
        switch self {
        case .search(let lat, let lng, let limit, let offset):
            // Inline `Encodable` keeps the wire format colocated with the case
            // and out of the public model layer.
            struct Body: Encodable {
                struct Location: Encodable {
                    let latitude: Double
                    let longitude: Double
                }
                let location: Location
                let limit: Int
                let offset: Int
            }
            // Encoding this fixed shape with `JSONEncoder()` cannot fail at
            // runtime; a `try!` keeps the call site readable. If it ever does
            // throw, that's a programmer error worth crashing on.
            return try! JSONEncoder().encode(
                Body(
                    location: .init(latitude: lat, longitude: lng),
                    limit: limit,
                    offset: offset
                )
            )
        }
    }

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
        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return request
    }
}
