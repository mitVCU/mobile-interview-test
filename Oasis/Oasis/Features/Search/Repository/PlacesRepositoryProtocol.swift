import Foundation

/// Data-layer contract for autocomplete searches. The remote implementation
/// lives in `RemotePlacesRepository`; tests use a mock conformance.
protocol PlacesRepositoryProtocol {
    func search(terms: String, limit: Int, offset: Int) async throws -> [Place]
}
