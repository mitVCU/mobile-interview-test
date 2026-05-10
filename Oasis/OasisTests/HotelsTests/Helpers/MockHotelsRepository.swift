import Foundation
@testable import Oasis

/// Repository test double. Modelled as an `actor` so concurrent reads of
/// captured values can't race with the `fetchHotels` call that updated them.
actor MockHotelsRepository: HotelsRepositoryProtocol {

    private(set) var fetchCallCount = 0
    private(set) var capturedLatitudes: [Double] = []
    private(set) var capturedLongitudes: [Double] = []
    private(set) var capturedLimits: [Int] = []
    private(set) var capturedOffsets: [Int] = []
    var result: Result<[Hotel], Error> = .success([])
    var artificialDelay: Duration = .zero

    func fetchHotels(
        latitude: Double,
        longitude: Double,
        limit: Int,
        offset: Int
    ) async throws -> [Hotel] {
        fetchCallCount += 1
        capturedLatitudes.append(latitude)
        capturedLongitudes.append(longitude)
        capturedLimits.append(limit)
        capturedOffsets.append(offset)
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        return try result.get()
    }

    func setResult(_ result: Result<[Hotel], Error>) {
        self.result = result
    }

    func setDelay(_ delay: Duration) {
        self.artificialDelay = delay
    }
}
