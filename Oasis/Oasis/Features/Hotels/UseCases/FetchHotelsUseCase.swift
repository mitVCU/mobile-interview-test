import Foundation

/// Domain-layer entry point for hotel listings. Mirrors `SearchPlacesUseCase`
/// in shape — the seam where business rules will go (sorting, filtering,
/// availability rules) without touching the view model.
protocol FetchHotelsUseCaseProtocol {
    func execute(latitude: Double, longitude: Double) async throws -> [Hotel]
}

final class FetchHotelsUseCase: FetchHotelsUseCaseProtocol {
    private let repository: any HotelsRepositoryProtocol

    init(repository: any HotelsRepositoryProtocol) {
        self.repository = repository
    }

    func execute(latitude: Double, longitude: Double) async throws -> [Hotel] {
        try await repository.fetchHotels(
            latitude: latitude,
            longitude: longitude,
            limit: 30,
            offset: 0
        )
    }
}
