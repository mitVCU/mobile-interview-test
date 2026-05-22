import Foundation

/// Single source of truth for every HTTP endpoint the app calls.
///
/// Each case carries its parameters as associated values; the rest of the
/// request shape (scheme, host, path, method, query items, body, headers) is
/// derived via `switch` over `self`. A single `urlRequest` getter assembles
/// the fully-formed `URLRequest` — repositories never touch `URLComponents`
/// or `setValue(_:forHTTPHeaderField:)` directly.
///
/// Adding a new endpoint means: add a case, extend each computed property's
/// `switch`. The compiler enforces exhaustiveness, so it's impossible to
/// forget the path/method/etc. for a new case.
enum Endpoint: Sendable {
    /// `GET /api/search/places/autocomplete?terms=…&limit=…&offset=…`
    case autocompletePlaces(terms: String, limit: Int, offset: Int)

    /// `POST /api/search/algolia_hotels_v7` with a JSON body of
    /// `{ "location": { "latitude":…, "longitude":… }, "limit":…, "offset":… }`
    case fetchHotels(latitude: Double, longitude: Double, limit: Int, offset: Int, filters: Filters?)

    // MARK: - Shared host

    private var scheme: String { "https" }
    private var host: String   { "staging-app.resortpass.com" }

    // MARK: - Per-case shape

    private var path: String {
        switch self {
        case .autocompletePlaces: return "/api/search/places/autocomplete"
        case .fetchHotels:        return "/api/search/algolia_hotels_v7"
        }
    }

    private var method: HTTPMethod {
        switch self {
        case .autocompletePlaces: return .get
        case .fetchHotels:        return .post
        }
    }

    private var queryItems: [URLQueryItem]? {
        switch self {
        case let .autocompletePlaces(terms, limit, offset):
            return [
                URLQueryItem(name: "terms",  value: terms),
                URLQueryItem(name: "limit",  value: String(limit)),
                URLQueryItem(name: "offset", value: String(offset))
            ]
        case .fetchHotels:
            return nil
        }
    }

    private var body: Data? {
        switch self {
        case .autocompletePlaces:
            return nil
        case let .fetchHotels(latitude, longitude, limit, offset, filter):
            // Inline `Encodable` keeps the wire format colocated with its
            // case and out of the public model layer.
            struct Body: Encodable {
                struct Location: Encodable {
                    let latitude: Double
                    let longitude: Double
                }
                let location: Location
                let limit: Int
                let offset: Int
                var product_categories: [Filter]?
            }
            // Encoding this fixed shape with a default `JSONEncoder` cannot
            // realistically fail. `try?` keeps the call site total — a
            // catastrophic encoding failure surfaces downstream as a request
            // with no body (the server returns 400), not a crash.
            return try? JSONEncoder().encode(
                Body(
                    location: .init(latitude: latitude, longitude: longitude),
                    limit: limit,
                    offset: offset,
                    product_categories: filter.map { [Filter(name: $0)] }
                )
            )
        }
    }

    // MARK: - Public surface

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

struct Filter: Codable {
    let name: Filters
}

enum Filters: String, Codable {
    case Pool = "pool"
    case Spa = "spa"
    case DayRoom = "day room"
}
