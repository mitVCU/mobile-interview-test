import Foundation
@testable import Oasis

actor MockFetchHotelsUseCase: FetchHotelsUseCaseProtocol {

    private(set) var executeCallCount = 0
    private(set) var capturedLatitudes: [Double] = []
    private(set) var capturedLongitudes: [Double] = []
    var result: Result<[Hotel], Error> = .success([])
    var artificialDelay: Duration = .zero

    func execute(latitude: Double, longitude: Double) async throws -> [Hotel] {
        executeCallCount += 1
        capturedLatitudes.append(latitude)
        capturedLongitudes.append(longitude)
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
