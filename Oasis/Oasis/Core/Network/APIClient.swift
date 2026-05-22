import Foundation
import OSLog

/// Single client for every API request the app makes.
///
///   - takes an `Endpoint` (value-type request descriptor)
///   - executes the call against `URLSession`
///   - maps transport outcomes onto `NetworkError`
///   - decodes the response body through `JSONDecoder.api`
///   - wraps any `DecodingError` as `NetworkError.decodingFailed`
///
/// View models depend on this protocol (two methods); test mocks only have
/// to fake those two methods rather than stubbing URLRequests and responses.
protocol APIClient: Sendable {
    /// Decode a single value of type `T` from the response body. Use for
    /// endpoints whose response root is an object (e.g. envelopes).
    func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T

    /// Decode `[T]` lossily — individual elements that fail to decode are
    /// silently dropped. Use for endpoints whose response root is an array.
    func sendLossyArray<T: Decodable & Sendable>(_ endpoint: Endpoint, of type: T.Type) async throws -> [T]
}

/// Production `APIClient` backed by `URLSession`.
///
/// Maps the raw transport outcome onto the app's `NetworkError` cases:
///   - `URLError` (no connection, timed out, host unreachable, …) → `.noConnectivity`
///   - non-`HTTPURLResponse` responses → `.invalidResponse`
///   - 2xx status → returns the body bytes
///   - 4xx status → `.clientError(statusCode:)`
///   - 5xx status → `.serverError(statusCode:)`
///   - any other status → `.invalidResponse`
///   - `DecodingError` thrown during JSON decoding → `.decodingFailed(_)`
final class URLSessionAPIClient: APIClient, Sendable {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Public surface

    func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        let data = try await fetch(endpoint)
        do {
            return try JSONDecoder.api.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingFailed(String(describing: error))
        }
    }

    func sendLossyArray<T: Decodable & Sendable>(_ endpoint: Endpoint, of type: T.Type) async throws -> [T] {
        let data = try await fetch(endpoint)
        do {
            // Decode through `LossyArray` directly (rather than the throwaway
            // `decodeLossyArray` convenience) so we can inspect `droppedCount`.
            // A non-zero count is worth surfacing — silent drops are exactly
            // how the lossy layer becomes a black hole.
            let lossy = try JSONDecoder.api.decode(LossyArray<T>.self, from: data)
            if lossy.droppedCount > 0 {
                Logger.networking.warning(
                    "Lossy array dropped \(lossy.droppedCount, privacy: .public) row(s) decoding \(String(describing: T.self), privacy: .public) \(lossy.elements.debugDescription)"
                )
            }
            return lossy.elements
        } catch {
            throw NetworkError.decodingFailed(String(describing: error))
        }
    }

    // MARK: - Transport

    /// Endpoint → bytes. Applies status-code and `URLError` mapping but does
    /// not look at the body shape. Private because decoding is the right
    /// public surface for callers — anything that wants raw `Data` should
    /// have a reason worth threading through the public type.
    @concurrent
    private func fetch(_ endpoint: Endpoint) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: endpoint.urlRequest)
        } catch is URLError {
            throw NetworkError.noConnectivity
        }

        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        switch http.statusCode {
        case 200..<300: return data
        case 400..<500: throw NetworkError.clientError(statusCode: http.statusCode)
        case 500..<600: throw NetworkError.serverError(statusCode: http.statusCode)
        default:        throw NetworkError.invalidResponse
        }
    }
}
