import Foundation

/// Data-layer contract for nearby-hotel queries.
protocol HotelsRepositoryProtocol {
    func fetchHotels(
        latitude: Double,
        longitude: Double,
        limit: Int,
        offset: Int
    ) async throws -> [Hotel]
}
