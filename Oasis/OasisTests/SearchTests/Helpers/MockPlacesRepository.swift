import Foundation
@testable import Oasis

/// Repository test double. Modelled as an `actor` so a view-model `Task`
/// concurrently reading `capturedTerms` or `searchCallCount` cannot race with
/// the `search` invocation that updated them.
actor MockPlacesRepository: PlacesRepositoryProtocol {

    var searchCallCount = 0
    var capturedTerms: [String] = []
    var capturedLimits: [Int] = []
    var capturedOffsets: [Int] = []
    var result: Result<[Place], Error> = .success([])
    var artificialDelay: Duration = .zero

    func search(terms: String, limit: Int, offset: Int) async throws -> [Place] {
        searchCallCount += 1
        capturedTerms.append(terms)
        capturedLimits.append(limit)
        capturedOffsets.append(offset)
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
