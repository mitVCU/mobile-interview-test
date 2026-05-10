import Foundation
@testable import Oasis

/// Use-case test double. Captures terms, returns staged results, and can hold
/// for an `artificialDelay` so the view-model's `loading` window is observable.
actor MockSearchPlacesUseCase: SearchPlacesUseCaseProtocol {

    private(set) var executeCallCount = 0
    private(set) var capturedTerms: [String] = []
    var result: Result<[Place], Error> = .success([])
    var artificialDelay: Duration = .zero

    func execute(terms: String) async throws -> [Place] {
        executeCallCount += 1
        capturedTerms.append(terms)
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        return try result.get()
    }

    func setResult(_ result: Result<[Place], Error>) {
        self.result = result
    }

    func setDelay(_ delay: Duration) {
        self.artificialDelay = delay
    }
}
