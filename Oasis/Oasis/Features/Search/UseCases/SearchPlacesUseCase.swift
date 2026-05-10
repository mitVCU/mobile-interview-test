import Foundation

/// Domain-layer entry point for search queries. Today this is a thin pass-through
/// to the repository; the abstraction is the right seam to add filtering,
/// ranking, history, or alternate sources without touching the view model.
protocol SearchPlacesUseCaseProtocol {
    func execute(terms: String) async throws -> [Place]
}

final class SearchPlacesUseCase: SearchPlacesUseCaseProtocol {
    private let repository: any PlacesRepositoryProtocol

    init(repository: any PlacesRepositoryProtocol) {
        self.repository = repository
    }

    func execute(terms: String) async throws -> [Place] {
        try await repository.search(terms: terms, limit: 10, offset: 0)
    }
}
