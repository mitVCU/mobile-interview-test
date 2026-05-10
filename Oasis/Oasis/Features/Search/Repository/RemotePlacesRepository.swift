import Foundation

/// Production places repository. Composes a `URLRequest` from `SearchEndpoint`,
/// hands it to the injected `HTTPClient`, and decodes the response through
/// the shared `JSONDecoder.api`. `DecodingError`s are wrapped as
/// `NetworkError.decodingFailed(_)` so callers see a single error type.
final class RemotePlacesRepository: PlacesRepositoryProtocol {

    private let client: any HTTPClient

    init(client: any HTTPClient) {
        self.client = client
    }

    func search(terms: String, limit: Int, offset: Int) async throws -> [Place] {
        let request = SearchEndpoint
            .autocomplete(terms: terms, limit: limit, offset: offset)
            .urlRequest
        let data = try await client.send(request)
        do {
            // Lossy decode: one bad row no longer fails the whole response.
            let decoded = try JSONDecoder.api.decodeLossyArray(of: Place.self, from: data)
            // Drop entries whose coordinates are null — those rows would lead
            // to a broken hotels screen since the next API call needs lat/lng.
            return decoded.filter { $0.latitude != nil && $0.longitude != nil }
        } catch {
            // [DEBUG] Remove after diagnosing.
            print("[DEBUG][PlacesRepo] decode error:", error)
            if let preview = String(data: data, encoding: .utf8)?.prefix(800) {
                print("[DEBUG][PlacesRepo] body preview:", preview)
            }
            throw NetworkError.decodingFailed(String(describing: error))
        }
    }
}
