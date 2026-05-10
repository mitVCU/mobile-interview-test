import Foundation

/// Production hotels repository. Composes the `URLRequest` from
/// `HotelsEndpoint`, sends it through the injected `HTTPClient`, and decodes
/// the response envelope through `JSONDecoder.api`. Mirrors `RemotePlacesRepository`
/// for consistency.
final class RemoteHotelsRepository: HotelsRepositoryProtocol {

    private let client: any HTTPClient

    init(client: any HTTPClient) {
        self.client = client
    }

    func fetchHotels(
        latitude: Double,
        longitude: Double,
        limit: Int,
        offset: Int
    ) async throws -> [Hotel] {
        let request = HotelsEndpoint
            .search(latitude: latitude, longitude: longitude, limit: limit, offset: offset)
            .urlRequest
        let data = try await client.send(request)
        do {
            return try JSONDecoder.api.decode(HotelsResponse.self, from: data).hotels
        } catch {
            // [DEBUG] Remove after diagnosing hotels-screen error.
            print("[DEBUG][HotelsRepo] decode error:", error)
            if let preview = String(data: data, encoding: .utf8)?.prefix(800) {
                print("[DEBUG][HotelsRepo] body preview:", preview)
            }
            throw NetworkError.decodingFailed(String(describing: error))
        }
    }
}
